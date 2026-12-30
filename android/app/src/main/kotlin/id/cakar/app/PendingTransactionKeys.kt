package id.cakar.app

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.io.FileNotFoundException
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Stores only the unresolved operation UUID, indexed by a device-keyed digest. */
internal class PendingTransactionKeys(private val context: Context) {
    private val keyStore by lazy { KeyStore.getInstance("AndroidKeyStore").apply { load(null) } }
    private val prefix = "pending-transaction-"
    private val encryptionAlias = "cakar-pending-transaction-aes-v1"
    private val indexAlias = "cakar-pending-transaction-hmac-v1"

    private fun file(intent: String): AtomicFile {
        // A full 180-period payoff includes a UUID, amounts and revision per period.
        require(intent.isNotBlank() && intent.length <= 65_536)
        val indexKey = keyStore.getKey(indexAlias, null) as? SecretKey
            ?: KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore").run {
                check(!hasPending()) { "Pending transaction index key unavailable" }
                init(KeyGenParameterSpec.Builder(indexAlias, KeyProperties.PURPOSE_SIGN)
                    .setDigests(KeyProperties.DIGEST_SHA256).build())
                generateKey()
            }
        val digest = Mac.getInstance("HmacSHA256").run {
            init(indexKey)
            doFinal(intent.toByteArray(Charsets.UTF_8))
        }
        val name = prefix + digest.joinToString("") { "%02x".format(it.toInt() and 255) }
        return AtomicFile(File(context.noBackupFilesDir, name))
    }

    private fun encryptionKey(create: Boolean): SecretKey {
        val current = keyStore.getKey(encryptionAlias, null) as? SecretKey
        if (current != null) return current
        check(create && !hasPending()) { "Pending transaction encryption key unavailable" }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(encryptionAlias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build())
            generateKey()
        }
    }

    private fun pendingFiles() = checkNotNull(context.noBackupFilesDir.listFiles())
        .filter { it.name.startsWith(prefix) }

    private fun hasPending() = pendingFiles().isNotEmpty()

    private fun read(file: AtomicFile): String? {
        val encrypted = try {
            file.readFully()
        } catch (_: FileNotFoundException) {
            check(!file.baseFile.exists())
            return null
        }
        require(encrypted.size == 64)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, encryptionKey(false), GCMParameterSpec(128, encrypted, 0, 12))
        cipher.updateAAD(file.baseFile.name.toByteArray())
        val key = cipher.doFinal(encrypted, 12, encrypted.size - 12).toString(Charsets.UTF_8)
        return UUID.fromString(key).toString()
    }

    fun acquire(intent: String, proposed: String): String {
        val file = file(intent)
        read(file)?.let { return it }
        check(pendingFiles().size < 128) { "Too many unresolved transactions" }
        val key = UUID.fromString(proposed).toString()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, encryptionKey(true))
        cipher.updateAAD(file.baseFile.name.toByteArray())
        val encrypted = cipher.iv + cipher.doFinal(key.toByteArray(Charsets.UTF_8))
        val stream = file.startWrite()
        try {
            stream.write(encrypted)
            file.finishWrite(stream)
        } catch (error: Exception) {
            file.failWrite(stream)
            throw error
        }
        return key
    }

    fun resolve(intent: String, key: String) {
        val file = file(intent)
        if (read(file) == key) {
            file.delete()
            check(!file.baseFile.exists())
        }
    }
}
