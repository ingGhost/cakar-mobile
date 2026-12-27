package id.cakar.app

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.io.FileNotFoundException
import java.nio.ByteBuffer
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec

/** The app lock is a device control. Firebase remains authoritative for identity. */
internal class DevicePin(private val context: Context) {
    private data class State(val seconds: Int, val attempts: Int, val salt: ByteArray, val verifier: ByteArray)

    private val keyAlias = "cakar-device-pin-v1"
    private val random = SecureRandom()
    private val keyStore by lazy { KeyStore.getInstance("AndroidKeyStore").apply { load(null) } }

    private fun file(owner: String): AtomicFile {
        val hash = MessageDigest.getInstance("SHA-256").digest(owner.toByteArray())
        return AtomicFile(File(context.noBackupFilesDir, "pin-" + hash.joinToString("") { "%02x".format(it.toInt() and 255) }))
    }

    private fun key(create: Boolean): SecretKey {
        val current = keyStore.getKey(keyAlias, null) as? SecretKey
        if (current != null) return current
        check(create) { "Device key unavailable" }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(KeyGenParameterSpec.Builder(keyAlias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build())
            generateKey()
        }
    }

    private fun read(owner: String): State? {
        val encrypted = try { file(owner).readFully() } catch (_: FileNotFoundException) {
            // Distinguish absent data from a file that cannot be opened.
            if (file(owner).baseFile.exists()) error("Verifier inaccessible")
            return null
        }
        require(encrypted.size == 88)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, encrypted, 0, 12))
        cipher.updateAAD(owner.toByteArray())
        val plain = cipher.doFinal(encrypted, 12, encrypted.size - 12)
        try {
            val bytes = ByteBuffer.wrap(plain)
            require(bytes.int == 1)
            val seconds = bytes.int
            val attempts = bytes.int
            require(seconds in setOf(0, 60, 300) && attempts in 0..5)
            val salt = ByteArray(16).also { bytes.get(it) }
            val verifier = ByteArray(32).also { bytes.get(it) }
            return State(seconds, attempts, salt, verifier)
        } finally {
            plain.fill(0)
        }
    }

    private fun write(owner: String, state: State) {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key(true))
        cipher.updateAAD(owner.toByteArray())
        val clear = ByteBuffer.allocate(60).putInt(1).putInt(state.seconds).putInt(state.attempts)
            .put(state.salt).put(state.verifier).array()
        val encrypted = try { cipher.iv + cipher.doFinal(clear) } finally { clear.fill(0) }
        val file = file(owner)
        val stream = file.startWrite()
        try {
            stream.write(encrypted)
            file.finishWrite(stream)
        } catch (error: Exception) {
            file.failWrite(stream)
            throw error
        }
    }

    private fun derive(pin: String?, salt: ByteArray): ByteArray {
        require(pin != null && Regex("[0-9]{6}").matches(pin))
        val chars = pin.toCharArray()
        val spec = PBEKeySpec(chars, salt, 600_000, 256)
        return try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        } finally {
            spec.clearPassword()
            chars.fill('\u0000')
        }
    }

    fun status(owner: String): Map<String, Any> {
        val state = read(owner) ?: return mapOf("enabled" to false)
        return mapOf("enabled" to true, "seconds" to state.seconds, "exhausted" to (state.attempts >= 5))
    }

    fun configure(owner: String, pin: String?, seconds: Int?) {
        require(seconds != null && seconds in setOf(0, 60, 300))
        val salt = ByteArray(16).also(random::nextBytes)
        val verifier = derive(pin, salt)
        try {
            write(owner, State(seconds, 0, salt, verifier))
        } finally {
            verifier.fill(0)
        }
    }

    fun verify(owner: String, pin: String?): String {
        val state = read(owner) ?: return "unavailable"
        if (state.attempts >= 5) return "reauthenticate"
        // Persist the attempt before deriving the key, including when the process is interrupted.
        val next = state.copy(attempts = state.attempts + 1)
        write(owner, next)
        val guess = derive(pin, state.salt)
        try {
            if (MessageDigest.isEqual(guess, state.verifier)) {
                write(owner, state.copy(attempts = 0))
                return "unlocked"
            }
            return if (next.attempts >= 5) "reauthenticate" else "incorrect"
        } finally {
            guess.fill(0)
            state.verifier.fill(0)
        }
    }

    fun clear(owner: String) {
        val file = file(owner)
        file.delete()
        check(!file.baseFile.exists())
    }
}
