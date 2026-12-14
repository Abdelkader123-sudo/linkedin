package com.example.traceur_app

import android.content.Context
import android.util.Base64
import android.util.Log
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.emptyPreferences
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.Query
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.first
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import org.json.JSONArray
import org.json.JSONTokener
import org.json.JSONObject

private val Context.traceurPreferences by preferencesDataStore(name = "traceur_preferences")

@Entity(tableName = "offline_entries", primaryKeys = ["scope", "storageKey"])
data class OfflineEntry(
    val scope: String,
    val storageKey: String,
    val value: String,
)

@Dao
interface OfflineEntryDao {
    @Query(
        "SELECT value FROM offline_entries " +
            "WHERE scope = :scope AND storageKey = :key",
    )
    fun observe(scope: String, key: String): Flow<String?>

    @Upsert
    suspend fun upsert(entry: OfflineEntry)

    @Query("DELETE FROM offline_entries WHERE scope = :scope AND storageKey = :key")
    suspend fun delete(scope: String, key: String)

    @Query(
        "SELECT * FROM offline_entries " +
            "WHERE scope = :scope AND substr(storageKey, 1, length(:prefix)) = :prefix",
    )
    fun observePrefix(scope: String, prefix: String): Flow<List<OfflineEntry>>
}

@Database(entities = [OfflineEntry::class], version = 1, exportSchema = false)
abstract class TraceurOfflineDatabase : RoomDatabase() {
    abstract fun offlineEntryDao(): OfflineEntryDao
}

class OfflinePersistence(context: Context) {
    private val appContext = context.applicationContext
    private val database by lazy {
        Room.databaseBuilder(
            appContext,
            TraceurOfflineDatabase::class.java,
            "traceur_offline.db",
        ).build()
    }

    private val preferences: DataStore<Preferences>
        get() = appContext.traceurPreferences

    private val safePreferences = preferences.data.catch { error ->
        if (error is IOException) emit(emptyPreferences()) else throw error
    }

    private val dao: OfflineEntryDao
        get() = database.offlineEntryDao()

    private val legacyPreferences
        get() = appContext.getSharedPreferences(
            LEGACY_PREFERENCES_NAME,
            Context.MODE_PRIVATE,
        )

    suspend fun read(scope: String, key: String): Any? =
        if (isPreferenceRecord(key)) {
            safePreferences.first()[dataStoreRecordKey(scope, key)]?.let(::decode)
        } else {
            dao.observe(scope, key).first()?.let(::decode)
        }

    suspend fun write(scope: String, key: String, value: Any?) {
        val serialized = encode(value)
        if (isPreferenceRecord(key)) {
            preferences.edit { it[dataStoreRecordKey(scope, key)] = serialized }
        } else {
            dao.upsert(OfflineEntry(scope, key, serialized))
        }
    }

    suspend fun delete(scope: String, key: String) {
        if (isPreferenceRecord(key)) {
            preferences.edit { it.remove(dataStoreRecordKey(scope, key)) }
        } else {
            dao.delete(scope, key)
        }
    }

    suspend fun readAll(scope: String, prefix: String): Map<String, Any?> =
        dao.observePrefix(scope, prefix).first()
            .associate { it.storageKey to decode(it.value) }

    suspend fun importLegacy(scope: String, values: Map<String, String>) {
        values.forEach { (key, value) -> write(scope, key, decode(value)) }
    }

    suspend fun readPreferenceString(key: String): String? {
        val saved = safePreferences.first()[stringPreferencesKey(key)]
        if (saved != null) return saved

        val legacyKey = "flutter.$key"
        val legacyValue = legacyPreferences.getString(legacyKey, null) ?: return null
        writePreferenceString(key, legacyValue)
        legacyPreferences.edit().remove(legacyKey).apply()
        return legacyValue
    }

    suspend fun writePreferenceString(key: String, value: String) {
        preferences.edit { it[stringPreferencesKey(key)] = value }
    }

    suspend fun readPreferenceBoolean(key: String): Boolean? {
        val saved =
            safePreferences.first()[
                androidx.datastore.preferences.core.booleanPreferencesKey(key)
            ]
        if (saved != null) return saved

        val legacyKey = "flutter.$key"
        if (!legacyPreferences.contains(legacyKey)) return null
        val legacyValue = legacyPreferences.getBoolean(legacyKey, false)
        writePreferenceBoolean(key, legacyValue)
        legacyPreferences.edit().remove(legacyKey).apply()
        return legacyValue
    }

    suspend fun writePreferenceBoolean(key: String, value: Boolean) {
        preferences.edit {
            it[androidx.datastore.preferences.core.booleanPreferencesKey(key)] = value
        }
    }

    suspend fun readPreferenceDouble(key: String): Double? =
        safePreferences.first()[doublePreferencesKey(key)]

    suspend fun writePreferenceDouble(key: String, value: Double) {
        preferences.edit { it[doublePreferencesKey(key)] = value }
    }

    suspend fun readPhoto(scope: String, animalId: String): ByteArray? =
        photoFile(scope, animalId).takeIf(File::isFile)?.readBytes()

    suspend fun writePhoto(scope: String, animalId: String, bytes: ByteArray) {
        val file = photoFile(scope, animalId)
        file.parentFile?.mkdirs()
        file.writeBytes(bytes)
    }

    suspend fun deletePhoto(scope: String, animalId: String) {
        val file = photoFile(scope, animalId)
        if (file.exists() && !file.delete()) {
            throw IOException("Impossible de supprimer la photo locale.")
        }
    }

    suspend fun loadMapTile(tileUrl: String): ByteArray? {
        val url = URL(tileUrl)
        require(url.protocol == "https" && url.host == OSM_TILE_HOST) {
            "Source de tuile cartographique non autorisée."
        }
        val file = File(mapTilesDirectory(), "${hash(tileUrl)}.tile")
        if (file.isFile && System.currentTimeMillis() - file.lastModified() < TILE_FRESH_AGE_MS) {
            return file.readBytes()
        }

        var connection: HttpURLConnection? = null
        try {
            connection = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = TILE_TIMEOUT_MS
                readTimeout = TILE_TIMEOUT_MS
                requestMethod = "GET"
                setRequestProperty("User-Agent", TILE_USER_AGENT)
            }
            if (connection.responseCode == HttpURLConnection.HTTP_OK) {
                val bytes = connection.inputStream.use { input ->
                    val output = ByteArrayOutputStream()
                    input.copyTo(output)
                    output.toByteArray()
                }
                if (bytes.isNotEmpty() && bytes.size <= MAX_TILE_BYTES) {
                    try {
                        file.parentFile?.mkdirs()
                        file.writeBytes(bytes)
                        trimMapTileCache()
                    } catch (error: IOException) {
                        Log.w(TAG, "Impossible de mettre la tuile en cache.", error)
                    }
                    return bytes
                }
            }
        } catch (error: IOException) {
            if (!file.isFile) {
                Log.i(TAG, "Tuile indisponible hors connexion.", error)
            }
        } finally {
            connection?.disconnect()
        }

        return file.takeIf(File::isFile)?.readBytes()
    }

    private fun isPreferenceRecord(key: String): Boolean = key == "parametres"

    private fun dataStoreRecordKey(scope: String, key: String) =
        stringPreferencesKey("${hash(scope)}_$key")

    private fun photoFile(scope: String, animalId: String): File {
        val file = File(
            File(appContext.filesDir, "traceur_photos/${hash(scope)}"),
            "${hash(animalId)}.image",
        )
        val oldFile = legacyPhotoFile(scope, animalId)
        if (!file.exists() && oldFile.isFile) {
            file.parentFile?.mkdirs()
            if (!oldFile.renameTo(file)) oldFile.copyTo(file, overwrite = false)
            oldFile.delete()
        }
        return file
    }

    private fun legacyPhotoFile(scope: String, animalId: String): File {
        val oldScope = Base64.encodeToString(
            scope.toByteArray(Charsets.UTF_8),
            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING,
        )
        val oldAnimalId = Base64.encodeToString(
            animalId.toByteArray(Charsets.UTF_8),
            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING,
        )
        return File(
            appContext.filesDir,
            "traceur_photos/$oldScope/$oldAnimalId.image",
        )
    }

    private fun mapTilesDirectory(): File = File(appContext.filesDir, "traceur_map_tiles")

    private fun trimMapTileCache() {
        val directory = mapTilesDirectory()
        val files = directory.listFiles()?.filter(File::isFile) ?: return
        var totalSize = files.sumOf(File::length)
        if (totalSize <= MAX_TILE_CACHE_BYTES) return

        for (file in files.sortedBy(File::lastModified)) {
            if (totalSize <= MAX_TILE_CACHE_BYTES) break
            val size = file.length()
            if (file.delete()) totalSize -= size
        }
    }

    private fun hash(value: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest(value.toByteArray(Charsets.UTF_8))
            .joinToString("") { byte -> "%02x".format(byte) }

    private fun encode(value: Any?): String = when (value) {
        null -> "null"
        is String -> JSONObject.quote(value)
        is Boolean -> value.toString()
        is Number -> {
            require(value.toDouble().isFinite()) { "Nombre de stockage invalide." }
            value.toString()
        }
        is Map<*, *> -> value.entries.joinToString(prefix = "{", postfix = "}") { (key, item) ->
            require(key is String) { "Clé de stockage invalide." }
            "${JSONObject.quote(key)}:${encode(item)}"
        }
        is List<*> -> value.joinToString(prefix = "[", postfix = "]") { encode(it) }
        else -> throw IllegalArgumentException("Type de donnée hors ligne invalide.")
    }

    private fun decode(value: String): Any? = fromJsonValue(JSONTokener(value).nextValue())

    private fun fromJsonValue(value: Any?): Any? = when (value) {
        is JSONObject -> buildMap {
            val keys = value.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                put(key, fromJsonValue(value.get(key)))
            }
        }
        is JSONArray -> (0 until value.length()).map { fromJsonValue(value.get(it)) }
        JSONObject.NULL -> null
        else -> value
    }

    private companion object {
        const val TAG = "TraceurOffline"
        const val LEGACY_PREFERENCES_NAME = "FlutterSharedPreferences"
        const val OSM_TILE_HOST = "tile.openstreetmap.org"
        const val TILE_USER_AGENT = "TraceurApp/1.0 (com.example.traceur_app)"
        const val TILE_TIMEOUT_MS = 2_000
        const val MAX_TILE_BYTES = 1_000_000
        const val MAX_TILE_CACHE_BYTES = 250L * 1024 * 1024
        const val TILE_FRESH_AGE_MS = 7L * 24 * 60 * 60 * 1000
    }
}
