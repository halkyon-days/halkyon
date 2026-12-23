package one.halky.taygete

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import java.io.File
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import org.json.JSONObject

/**
 * Downloads the marked playlists' tracks (ADR 0030, D52), the open app's and while it is closed:
 * the tracks the app last listed as missing ([schedule]), every 6 hours and once whenever the list
 * changes, on an unmetered network with the battery and the storage not low. [MusicFetcher]
 * fetches them, one run at a time in the process, and runs again while the list changed under it;
 * the open app hears of each track through [fetched].
 */
class MusicWorker(context: Context, parameters: WorkerParameters) : CoroutineWorker(context, parameters) {
  override suspend fun doWork(): Result =
    lock.withLock {
      withContext(Dispatchers.IO) {
        val tokens = JellyfinTokens.of(applicationContext)
        val fetcher =
          MusicFetcher(
            token = tokens::read,
            tempo = { file ->
              try {
                MusicBridge.of(file)
              } catch (error: Exception) {
                Log.w("Music", "Tempo not worked out: ${error.javaClass.simpleName}")
                null
              }
            },
            stopped = { isStopped },
            fetched = { main.post { fetched?.invoke() } },
          )
        var read: String? = null
        while (true) {
          val text = configFile(applicationContext).takeIf { it.exists() }?.readText() ?: break
          if (text == read) break
          read = text
          val job = jobOf(text) ?: break
          when (fetcher.fetch(job)) {
            MusicFetcher.Outcome.UNREACHABLE -> return@withContext Result.retry()
            MusicFetcher.Outcome.DONE -> continue
            else -> break
          }
        }
        Result.success()
      }
    }

  companion object {
    private const val CONFIG = "music_background.json"
    private const val PERIODIC = "music-fetch"
    private const val NOW = "music-fetch-now"
    // WorkManager keeps each work's worker by its class's name: the work
    // enqueued under the former names, before the packages' rename (ADR 0045,
    // step 3), names a class gone and fails as it next runs. Cancelled on
    // every schedule; the names it is enqueued under now are new.
    private val FORMER = listOf("music-tracks", "music-tracks-now")
    private val lock = Mutex()
    private val main = Handler(Looper.getMainLooper())

    /** Called on the main thread after each track fetched, while the app listens. */
    @Volatile var fetched: (() -> Unit)? = null

    /** Fetches the tracks [config] lists (JSON: `person`, `folder`, `address`, `client`, `tracks`), or none where it is null. */
    fun schedule(context: Context, config: String?) {
      val work = WorkManager.getInstance(context)
      val file = configFile(context)
      FORMER.forEach(work::cancelUniqueWork)
      if (config == null) {
        file.delete()
        work.cancelUniqueWork(PERIODIC)
        work.cancelUniqueWork(NOW)
        return
      }
      val part = File(file.path + ".part")
      part.writeText(config)
      part.renameTo(file)
      val constraints =
        Constraints.Builder()
          .setRequiredNetworkType(NetworkType.UNMETERED)
          .setRequiresBatteryNotLow(true)
          .setRequiresStorageNotLow(true)
          .build()
      work.enqueueUniquePeriodicWork(
        PERIODIC,
        ExistingPeriodicWorkPolicy.KEEP,
        PeriodicWorkRequestBuilder<MusicWorker>(6, TimeUnit.HOURS).setConstraints(constraints).build(),
      )
      // A run under way reads the new list as it ends; one waiting reads it as it starts.
      work.enqueueUniqueWork(
        NOW,
        ExistingWorkPolicy.KEEP,
        OneTimeWorkRequestBuilder<MusicWorker>().setConstraints(constraints).build(),
      )
    }

    private fun configFile(context: Context) = File(context.noBackupFilesDir, CONFIG)

    private fun jobOf(text: String): MusicFetcher.Job? =
      runCatching {
          val json = JSONObject(text)
          val tracks = json.getJSONArray("tracks")
          MusicFetcher.Job(
            person = json.getString("person"),
            folder = File(json.getString("folder")),
            address = json.getString("address"),
            client = json.getString("client"),
            tracks =
              (0 until tracks.length()).map {
                val track = tracks.getJSONObject(it)
                MusicFetcher.Track(
                  track.getString("id"),
                  track.getString("path"),
                  track.optBoolean("analyse", true),
                  track.optString("copy", "original"),
                )
              },
          )
        }
        .onFailure { Log.w("Music", "The music job's list not read: ${it.javaClass.simpleName}") }
        .getOrNull()
  }
}
