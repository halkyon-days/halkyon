package one.halky.taygete

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Log
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * The person's Jellyfin token, in one store of Taygete's (ADR 0030, D52), which the app reads over
 * the music channel and the music job reads directly: a file per person in [folder], sealed
 * with AES-GCM under [key] (a key Android's Keystore holds and never lets out), the person's ID
 * as its associated data, so that a file under another's name opens for no one. A file that
 * doesn't open (the key gone with a restore) is none, and deleted.
 */
class JellyfinTokens(
  private val folder: File,
  private val key: () -> SecretKey,
  private val warn: (String) -> Unit = { Log.w("Music", it) },
) {
  fun read(person: String): String? {
    val file = fileOf(person)
    if (!file.exists()) return null
    return try {
      val bytes = file.readBytes()
      require(bytes.size > 1 + IV_BYTES && bytes[0] == VERSION)
      val cipher = Cipher.getInstance(CIPHER)
      cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(TAG_BITS, bytes, 1, IV_BYTES))
      cipher.updateAAD(person.toByteArray())
      String(cipher.doFinal(bytes, 1 + IV_BYTES, bytes.size - 1 - IV_BYTES), Charsets.UTF_8)
    } catch (error: Exception) {
      warn("The Jellyfin token not read: ${error.javaClass.simpleName}")
      file.delete()
      null
    }
  }

  /** Keeps [token] for [person]; null forgets it. */
  fun keep(person: String, token: String?) {
    val file = fileOf(person)
    if (token == null) {
      file.delete()
      return
    }
    val cipher = Cipher.getInstance(CIPHER)
    // The Keystore makes the IV itself.
    cipher.init(Cipher.ENCRYPT_MODE, key())
    cipher.updateAAD(person.toByteArray())
    val sealed = cipher.doFinal(token.toByteArray(Charsets.UTF_8))
    folder.mkdirs()
    val part = File(folder, "$person.part")
    part.writeBytes(byteArrayOf(VERSION) + cipher.iv + sealed)
    check(part.renameTo(file))
  }

  /** Forgets everyone's token but [person]'s (one person's folder at a time). */
  fun forgetOthers(person: String) {
    fileOf(person)
    folder.listFiles()?.filter { it.name != person }?.forEach { it.delete() }
  }

  private fun fileOf(person: String): File {
    require(Regex("[A-Za-z0-9-]+").matches(person)) { "Not a person's ID" }
    return File(folder, person)
  }

  companion object {
    private const val VERSION: Byte = 1
    private const val IV_BYTES = 12
    private const val TAG_BITS = 128
    private const val CIPHER = "AES/GCM/NoPadding"
    private const val ALIAS = "taygete_jellyfin"

    fun of(context: Context) = JellyfinTokens(File(context.noBackupFilesDir, "jellyfin"), ::keystoreKey)

    /** Taygete's key for the tokens in Android's Keystore, made once. */
    @Synchronized
    private fun keystoreKey(): SecretKey {
      val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
      (store.getKey(ALIAS, null) as SecretKey?)?.let { return it }
      return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        .apply {
          init(
            KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
              .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
              .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
              .setKeySize(256)
              .build()
          )
        }
        .generateKey()
    }
  }
}
