package com.fj.sonora_music

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.content.ContentValues
import android.content.IntentSender
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.media.audiofx.EnvironmentalReverb
import android.media.audiofx.Virtualizer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import androidx.core.app.NotificationCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.charset.StandardCharsets

class MainActivity : AudioServiceActivity() {

    companion object {
        private const val MEDIA_CHANNEL = "com.fj.sonora_music/media"
        private const val EFFECTS_CHANNEL = "com.fj.sonora_music/audio_effects"
        const val NOTIFICATION_CHANNEL_NAME = "com.fj.sonora_music/playback_notification"
        // Same id + channel audio_service uses, so this guaranteed
        // notification replaces (never duplicates) the media notification.
        const val PLAYBACK_NOTIFICATION_ID = 1124
        const val PLAYBACK_CHANNEL_ID = "com.fj.sonora_music.playback"
        var playbackActionCallback: ((String) -> Unit)? = null
        private const val REQUEST_DELETE_CODE = 4001
        private const val REQUEST_WRITE_CODE = 4002
    }

    private val ioScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    // Pending Scoped Storage IntentSender result
    private var pendingDeleteResult: MethodChannel.Result? = null
    private var pendingWriteResult: MethodChannel.Result? = null
    private var pendingWriteAction: (() -> Map<String, Any?>)? = null

    // Native Android AudioEffect instances bound to ExoPlayer's audioSessionId
    private var currentSessionId: Int = 0
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var presetReverb: EnvironmentalReverb? = null
    private var currentReverbPreset: Int = 0
    private var loudnessEnhancer: LoudnessEnhancer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleMediaCall(call, result)
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EFFECTS_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleEffectsCall(call, result)
            }

        val notificationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL_NAME
        )
        playbackActionCallback = { action ->
            notificationChannel.invokeMethod("action", action)
        }
        notificationChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "show" -> {
                    showPlaybackNotification(
                        title = call.argument<String>("title") ?: "SONORA MUSIC",
                        artist = call.argument<String>("artist") ?: "",
                        album = call.argument<String>("album") ?: "",
                        playing = call.argument<Boolean>("playing") ?: false,
                        artworkPath = call.argument<String>("artworkPath")
                    )
                    result.success(null)
                }
                "cancel" -> {
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                    nm.cancel(PLAYBACK_NOTIFICATION_ID)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun actionPendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, PlaybackActionReceiver::class.java).apply {
            this.action = "com.fj.sonora_music.action.$action"
            putExtra("playback_action", action)
        }
        return PendingIntent.getBroadcast(
            this, requestCode, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun showPlaybackNotification(
        title: String,
        artist: String,
        album: String,
        playing: Boolean,
        artworkPath: String?
    ) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            nm.getNotificationChannel(PLAYBACK_CHANNEL_ID) == null
        ) {
            val channel = NotificationChannel(
                PLAYBACK_CHANNEL_ID,
                "SONORA Music Playback",
                NotificationManager.IMPORTANCE_LOW
            )
            channel.description = "Offline music playback controls and now playing info"
            channel.setShowBadge(false)
            nm.createNotificationChannel(channel)
        }

        val contentIntent = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, PLAYBACK_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(artist)
            .setSubText(album)
            .setContentIntent(contentIntent)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(playing)
            .setShowWhen(false)
            .setOnlyAlertOnce(true)
            .addAction(
                android.R.drawable.ic_media_previous, "Previous",
                actionPendingIntent("previous", 1)
            )
            .addAction(
                if (playing) android.R.drawable.ic_media_pause
                else android.R.drawable.ic_media_play,
                if (playing) "Pause" else "Play",
                actionPendingIntent("play_pause", 2)
            )
            .addAction(
                android.R.drawable.ic_media_next, "Next",
                actionPendingIntent("next", 3)
            )

        if (!artworkPath.isNullOrBlank()) {
            try {
                val artFile = File(artworkPath)
                if (artFile.exists() && artFile.length() > 0) {
                    BitmapFactory.decodeFile(artworkPath)?.let { bmp ->
                        builder.setLargeIcon(bmp)
                    }
                }
            } catch (_: Exception) {
            }
        }

        nm.notify(PLAYBACK_NOTIFICATION_ID, builder.build())
    }

    override fun onDestroy() {
        releaseEffects()
        ioScope.cancel()
        super.onDestroy()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_DELETE_CODE) {
            val res = pendingDeleteResult
            pendingDeleteResult = null
            res?.success(resultCode == Activity.RESULT_OK)
        } else if (requestCode == REQUEST_WRITE_CODE) {
            val res = pendingWriteResult
            val action = pendingWriteAction
            pendingWriteResult = null
            pendingWriteAction = null
            if (resultCode == Activity.RESULT_OK && action != null) {
                ioScope.launch {
                    val map = action.invoke()
                    withContext(Dispatchers.Main) { res?.success(map) }
                }
            } else {
                res?.success(mapOf("success" to false, "message" to "Permission denied by user"))
            }
        }
    }

    // =========================================================================
    // MEDIA STORE, METADATA, ARTWORK & FILE MANAGEMENT
    // =========================================================================

    private fun handleMediaCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scanAudioFiles" -> {
                ioScope.launch {
                    try {
                        val songs = scanDeviceAudio()
                        withContext(Dispatchers.Main) { result.success(songs) }
                    } catch (e: Exception) {
                        withContext(Dispatchers.Main) {
                            result.error("SCAN_ERROR", e.localizedMessage, null)
                        }
                    }
                }
            }

            "getSongTechnicalInfo" -> {
                val path = call.argument<String>("path") ?: ""
                ioScope.launch {
                    val info = readTechnicalMetadata(path)
                    withContext(Dispatchers.Main) { result.success(info) }
                }
            }

            "updateSongMetadata" -> {
                val mediaStoreId = (call.argument<Number>("mediaStoreId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                val title = call.argument<String>("title") ?: ""
                val artist = call.argument<String>("artist") ?: ""
                val album = call.argument<String>("album") ?: ""
                val genre = call.argument<String>("genre") ?: ""
                val year = call.argument<Int>("year") ?: 0
                val track = call.argument<Int>("track") ?: 0
                val artworkPath = call.argument<String>("artworkPath")

                ioScope.launch {
                    val outcome = performMetadataUpdate(
                        mediaStoreId, path, title, artist, album, genre, year, track, artworkPath, result
                    )
                    if (outcome != null) {
                        withContext(Dispatchers.Main) { result.success(outcome) }
                    }
                }
            }

            "deleteAudioFile" -> {
                val mediaStoreId = (call.argument<Number>("mediaStoreId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                ioScope.launch {
                    deleteAudioFromDevice(mediaStoreId, path, result)
                }
            }

            "renameAudioFile" -> {
                val mediaStoreId = (call.argument<Number>("mediaStoreId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                val newName = call.argument<String>("newName") ?: ""
                ioScope.launch {
                    val resMap = renameAudioOnDevice(mediaStoreId, path, newName)
                    withContext(Dispatchers.Main) { result.success(resMap) }
                }
            }

            "getStorageStats" -> {
                ioScope.launch {
                    val stats = getDeviceStorageInfo()
                    withContext(Dispatchers.Main) { result.success(stats) }
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun scanDeviceAudio(): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val artDir = File(cacheDir, "art_cache").apply { if (!exists()) mkdirs() }

        // Build genre lookup map on Android < 11
        val genreMap = mutableMapOf<Long, String>()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            try {
                val genresUri = MediaStore.Audio.Genres.EXTERNAL_CONTENT_URI
                contentResolver.query(
                    genresUri,
                    arrayOf(MediaStore.Audio.Genres._ID, MediaStore.Audio.Genres.NAME),
                    null, null, null
                )?.use { gCursor ->
                    val idCol = gCursor.getColumnIndex(MediaStore.Audio.Genres._ID)
                    val nameCol = gCursor.getColumnIndex(MediaStore.Audio.Genres.NAME)
                    while (gCursor.moveToNext()) {
                        val gId = gCursor.getLong(idCol)
                        val gName = gCursor.getString(nameCol) ?: continue
                        val membersUri = MediaStore.Audio.Genres.Members.getContentUri("external", gId)
                        contentResolver.query(
                            membersUri,
                            arrayOf(MediaStore.Audio.Genres.Members.AUDIO_ID),
                            null, null, null
                        )?.use { mCursor ->
                            val audioIdCol = mCursor.getColumnIndex(MediaStore.Audio.Genres.Members.AUDIO_ID)
                            while (mCursor.moveToNext()) {
                                val aId = mCursor.getLong(audioIdCol)
                                if (!genreMap.containsKey(aId) && gName.isNotBlank()) {
                                    genreMap[aId] = gName
                                }
                            }
                        }
                    }
                }
            } catch (_: Exception) {
            }
        }

        val projectionList = mutableListOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ARTIST_ID,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.YEAR
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            projectionList.add(MediaStore.Audio.Media.GENRE)
        }

        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND ${MediaStore.Audio.Media.DURATION} > 3000"
        val sortOrder = "${MediaStore.Audio.Media.DATE_ADDED} DESC"

        contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projectionList.toTypedArray(),
            selection,
            null,
            sortOrder
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val artistIdIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST_ID)
            val albumIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val sizeIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val dataIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val dateAddedIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val trackIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
            val mimeIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
            val yearIdx = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
            val genreIdx = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                cursor.getColumnIndex(MediaStore.Audio.Media.GENRE)
            } else -1

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idIdx)
                val filePath = cursor.getString(dataIdx) ?: ""
                if (filePath.isEmpty() || !File(filePath).exists()) continue

                val contentUri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id
                ).toString()

                val title = cursor.getString(titleIdx)?.takeIf { it.isNotBlank() }
                    ?: File(filePath).nameWithoutExtension
                val rawArtist = cursor.getString(artistIdx)
                val artist = if (rawArtist.isNullOrBlank() || rawArtist == "<unknown>") "Unknown Artist" else rawArtist
                val artistId = cursor.getLong(artistIdIdx)
                val rawAlbum = cursor.getString(albumIdx)
                val album = if (rawAlbum.isNullOrBlank() || rawAlbum == "<unknown>") "Unknown Album" else rawAlbum
                val albumId = cursor.getLong(albumIdIdx)
                val duration = cursor.getLong(durationIdx)
                val size = cursor.getLong(sizeIdx)
                val dateAdded = cursor.getLong(dateAddedIdx) * 1000L
                val rawTrack = cursor.getInt(trackIdx)
                val discNumber = if (rawTrack >= 1000) rawTrack / 1000 else 1
                val trackNumber = if (rawTrack >= 1000) rawTrack % 1000 else rawTrack
                val mimeType = cursor.getString(mimeIdx) ?: "audio/mpeg"
                val year = cursor.getInt(yearIdx)

                val ext = File(filePath).extension.uppercase().ifBlank {
                    when {
                        mimeType.contains("flac") -> "FLAC"
                        mimeType.contains("mp4") || mimeType.contains("aac") -> "M4A"
                        mimeType.contains("ogg") -> "OGG"
                        mimeType.contains("opus") -> "OPUS"
                        mimeType.contains("wav") -> "WAV"
                        else -> "MP3"
                    }
                }

                var genre = if (genreIdx >= 0) cursor.getString(genreIdx) else genreMap[id]
                if (genre.isNullOrBlank()) genre = "Unknown"

                val artPath = extractAndCacheArtwork(artDir, id, albumId, contentUri, filePath)
                val folderFile = File(filePath).parentFile
                val folderPath = folderFile?.absolutePath ?: ""
                val folderName = folderFile?.name ?: "Internal"

                list.add(
                    mapOf(
                        "mediaStoreId" to id,
                        "contentUri" to contentUri,
                        "filePath" to filePath,
                        "title" to title,
                        "artist" to artist,
                        "artistId" to artistId,
                        "album" to album,
                        "albumId" to albumId,
                        "genre" to genre,
                        "durationMs" to duration,
                        "fileSize" to size,
                        "mimeType" to mimeType,
                        "format" to ext,
                        "year" to year,
                        "trackNumber" to trackNumber,
                        "discNumber" to discNumber,
                        "artworkPath" to artPath,
                        "dateAdded" to dateAdded,
                        "folderPath" to folderPath,
                        "folderName" to folderName
                    )
                )
            }
        }
        return list
    }

    private fun extractAndCacheArtwork(
        artDir: File,
        songId: Long,
        albumId: Long,
        contentUri: String,
        filePath: String
    ): String? {
        val targetFile = if (albumId > 0) {
            File(artDir, "album_$albumId.jpg")
        } else {
            File(artDir, "song_$songId.jpg")
        }
        if (targetFile.exists() && targetFile.length() > 0) {
            return targetFile.absolutePath
        }

        // 1. Try MediaStore album thumbnail on Android 10+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val albumUri = ContentUris.withAppendedId(
                    Uri.parse("content://media/external/audio/albumart"), albumId
                )
                val bmp = contentResolver.loadThumbnail(albumUri, Size(512, 512), null)
                FileOutputStream(targetFile).use { out ->
                    bmp.compress(Bitmap.CompressFormat.JPEG, 88, out)
                }
                bmp.recycle()
                if (targetFile.exists() && targetFile.length() > 0) return targetFile.absolutePath
            } catch (_: Exception) {
            }
            try {
                val bmp = contentResolver.loadThumbnail(Uri.parse(contentUri), Size(512, 512), null)
                FileOutputStream(targetFile).use { out ->
                    bmp.compress(Bitmap.CompressFormat.JPEG, 88, out)
                }
                bmp.recycle()
                if (targetFile.exists() && targetFile.length() > 0) return targetFile.absolutePath
            } catch (_: Exception) {
            }
        }

        // 2. Fallback: embedded art from file via MediaMetadataRetriever
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(filePath)
            val embedded = retriever.embeddedPicture
            if (embedded != null && embedded.isNotEmpty()) {
                FileOutputStream(targetFile).use { it.write(embedded) }
                if (targetFile.exists() && targetFile.length() > 0) return targetFile.absolutePath
            }
        } catch (_: Exception) {
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
        return null
    }

    private fun readTechnicalMetadata(path: String): Map<String, Any?> {
        val resultMap = mutableMapOf<String, Any?>(
            "bitrate" to 0,
            "sampleRate" to 0,
            "genre" to null,
            "year" to 0,
            "embeddedLyrics" to null
        )
        if (path.isBlank() || !File(path).exists()) return resultMap

        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val bitrateStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)
            resultMap["bitrate"] = (bitrateStr?.toIntOrNull() ?: 0) / 1000 // kbps
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val srStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_SAMPLERATE)
                resultMap["sampleRate"] = srStr?.toIntOrNull() ?: 44100
            } else {
                resultMap["sampleRate"] = 44100
            }
            resultMap["genre"] = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE)
            val yearStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)
            resultMap["year"] = yearStr?.take(4)?.toIntOrNull() ?: 0
        } catch (_: Exception) {
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }

        // Parse ID3v2 USLT (unsynchronized lyrics) if MP3
        if (path.lowercase().endsWith(".mp3")) {
            resultMap["embeddedLyrics"] = parseMp3UsltLyrics(File(path))
        }
        return resultMap
    }

    private fun parseMp3UsltLyrics(file: File): String? {
        return try {
            RandomAccessFile(file, "r").use { raf ->
                val header = ByteArray(10)
                if (raf.read(header) < 10) return null
                if (header[0] != 'I'.code.toByte() || header[1] != 'D'.code.toByte() || header[2] != '3'.code.toByte()) {
                    return null
                }
                val version = header[3].toInt() and 0xFF
                val tagSize = ((header[6].toInt() and 0x7F) shl 21) or
                        ((header[7].toInt() and 0x7F) shl 14) or
                        ((header[8].toInt() and 0x7F) shl 7) or
                        (header[9].toInt() and 0x7F)

                var pos = 10L
                val end = 10L + tagSize
                while (pos + 10 < end && pos + 10 < file.length()) {
                    raf.seek(pos)
                    val frameHeader = ByteArray(10)
                    if (raf.read(frameHeader) < 10) break
                    val frameId = String(frameHeader, 0, 4, StandardCharsets.ISO_8859_1)
                    if (frameId.all { it == '\u0000' }) break

                    val frameSize = if (version >= 4) {
                        ((frameHeader[4].toInt() and 0x7F) shl 21) or
                                ((frameHeader[5].toInt() and 0x7F) shl 14) or
                                ((frameHeader[6].toInt() and 0x7F) shl 7) or
                                (frameHeader[7].toInt() and 0x7F)
                    } else {
                        ((frameHeader[4].toInt() and 0xFF) shl 24) or
                                ((frameHeader[5].toInt() and 0xFF) shl 16) or
                                ((frameHeader[6].toInt() and 0xFF) shl 8) or
                                (frameHeader[7].toInt() and 0xFF)
                    }

                    if (frameSize <= 0 || pos + 10 + frameSize > end) break

                    if (frameId == "USLT") {
                        val payload = ByteArray(frameSize)
                        raf.readFully(payload)
                        if (payload.size > 4) {
                            val encoding = payload[0].toInt() and 0xFF
                            val charset = when (encoding) {
                                1 -> StandardCharsets.UTF_16
                                2 -> StandardCharsets.UTF_16BE
                                3 -> StandardCharsets.UTF_8
                                else -> StandardCharsets.ISO_8859_1
                            }
                            // Skip 1 byte encoding + 3 bytes language + null-terminated content descriptor
                            var idx = 4
                            while (idx < payload.size) {
                                if (encoding == 1 || encoding == 2) {
                                    if (idx + 1 < payload.size && payload[idx] == 0.toByte() && payload[idx + 1] == 0.toByte()) {
                                        idx += 2
                                        break
                                    }
                                    idx += 2
                                } else {
                                    if (payload[idx] == 0.toByte()) {
                                        idx += 1
                                        break
                                    }
                                    idx++
                                }
                            }
                            if (idx < payload.size) {
                                val text = String(payload, idx, payload.size - idx, charset).trim('\u0000', ' ')
                                if (text.isNotEmpty()) return text
                            }
                        }
                    }
                    pos += 10L + frameSize
                }
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private suspend fun performMetadataUpdate(
        mediaStoreId: Long,
        path: String,
        title: String,
        artist: String,
        album: String,
        genre: String,
        year: Int,
        track: Int,
        artworkPath: String?,
        channelResult: MethodChannel.Result
    ): Map<String, Any?>? {
        val file = File(path)
        if (!file.exists()) {
            return mapOf("success" to false, "message" to "Audio file not found on device")
        }

        val action: () -> Map<String, Any?> = {
            try {
                // 1. Update MediaStore entry
                if (mediaStoreId > 0) {
                    val uri = ContentUris.withAppendedId(
                        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId
                    )
                    val values = ContentValues().apply {
                        put(MediaStore.Audio.Media.TITLE, title)
                        put(MediaStore.Audio.Media.ARTIST, artist)
                        put(MediaStore.Audio.Media.ALBUM, album)
                        if (year > 0) put(MediaStore.Audio.Media.YEAR, year)
                        if (track > 0) put(MediaStore.Audio.Media.TRACK, track)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && genre.isNotBlank()) {
                            put(MediaStore.Audio.Media.GENRE, genre)
                        }
                    }
                    contentResolver.update(uri, values, null, null)
                }

                // 2. Write ID3v2.3 tags cleanly if MP3 and directly writable
                var fileTagged = false
                if (path.lowercase().endsWith(".mp3") && file.canWrite()) {
                    fileTagged = writeMp3Id3v23(file, title, artist, album, genre, year, track, artworkPath)
                }

                MediaScannerConnection.scanFile(this, arrayOf(path), null, null)
                mapOf(
                    "success" to true,
                    "fileTagged" to fileTagged,
                    "message" to if (fileTagged) "Metadata & ID3 tags updated" else "Library & MediaStore metadata updated"
                )
            } catch (sec: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && mediaStoreId > 0) {
                    throw sec
                }
                mapOf("success" to false, "message" to "Storage permission denied for this file")
            } catch (e: Exception) {
                mapOf("success" to false, "message" to (e.localizedMessage ?: "Failed to update metadata"))
            }
        }

        return try {
            action.invoke()
        } catch (sec: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && mediaStoreId > 0) {
                val uri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId
                )
                val pi = MediaStore.createWriteRequest(contentResolver, listOf(uri))
                withContext(Dispatchers.Main) {
                    pendingWriteResult = channelResult
                    pendingWriteAction = action
                    startIntentSenderForResult(
                        pi.intentSender, REQUEST_WRITE_CODE, null, 0, 0, 0
                    )
                }
                null
            } else {
                mapOf("success" to false, "message" to "Permission denied")
            }
        }
    }

    private fun writeMp3Id3v23(
        file: File,
        title: String,
        artist: String,
        album: String,
        genre: String,
        year: Int,
        track: Int,
        artworkPath: String?
    ): Boolean {
        return try {
            val existingBytes = file.readBytes()
            var audioOffset = 0
            if (existingBytes.size >= 10 &&
                existingBytes[0] == 'I'.code.toByte() &&
                existingBytes[1] == 'D'.code.toByte() &&
                existingBytes[2] == '3'.code.toByte()
            ) {
                val oldSize = ((existingBytes[6].toInt() and 0x7F) shl 21) or
                        ((existingBytes[7].toInt() and 0x7F) shl 14) or
                        ((existingBytes[8].toInt() and 0x7F) shl 7) or
                        (existingBytes[9].toInt() and 0x7F)
                audioOffset = (10 + oldSize).coerceAtMost(existingBytes.size)
            }

            val frames = ByteArrayOutputStream()
            fun writeTextFrame(frameId: String, text: String) {
                if (text.isBlank()) return
                val textBytes = text.toByteArray(StandardCharsets.UTF_16)
                val payloadSize = 1 + textBytes.size
                frames.write(frameId.toByteArray(StandardCharsets.ISO_8859_1))
                frames.write((payloadSize shr 24) and 0xFF)
                frames.write((payloadSize shr 16) and 0xFF)
                frames.write((payloadSize shr 8) and 0xFF)
                frames.write(payloadSize and 0xFF)
                frames.write(0)
                frames.write(0)
                frames.write(1) // UTF-16 with BOM
                frames.write(textBytes)
            }

            writeTextFrame("TIT2", title)
            writeTextFrame("TPE1", artist)
            writeTextFrame("TALB", album)
            writeTextFrame("TCON", genre)
            if (year > 0) writeTextFrame("TYER", year.toString())
            if (track > 0) writeTextFrame("TRCK", track.toString())

            if (!artworkPath.isNullOrBlank()) {
                val artFile = File(artworkPath)
                if (artFile.exists() && artFile.length() < 4 * 1024 * 1024) {
                    val imgBytes = artFile.readBytes()
                    val mime = "image/jpeg".toByteArray(StandardCharsets.ISO_8859_1)
                    val apicOut = ByteArrayOutputStream()
                    apicOut.write(0) // ISO-8859-1
                    apicOut.write(mime)
                    apicOut.write(0)
                    apicOut.write(3) // Cover (front)
                    apicOut.write(0) // empty description
                    apicOut.write(imgBytes)
                    val apicBytes = apicOut.toByteArray()
                    val s = apicBytes.size
                    frames.write("APIC".toByteArray(StandardCharsets.ISO_8859_1))
                    frames.write((s shr 24) and 0xFF)
                    frames.write((s shr 16) and 0xFF)
                    frames.write((s shr 8) and 0xFF)
                    frames.write(s and 0xFF)
                    frames.write(0)
                    frames.write(0)
                    frames.write(apicBytes)
                }
            }

            val frameBytes = frames.toByteArray()
            val tagSize = frameBytes.size
            val header = byteArrayOf(
                'I'.code.toByte(), 'D'.code.toByte(), '3'.code.toByte(),
                3, 0, 0,
                ((tagSize shr 21) and 0x7F).toByte(),
                ((tagSize shr 14) and 0x7F).toByte(),
                ((tagSize shr 7) and 0x7F).toByte(),
                (tagSize and 0x7F).toByte()
            )

            val tempFile = File(file.parentFile, "${file.name}.tmp_sonora")
            FileOutputStream(tempFile).use { out ->
                out.write(header)
                out.write(frameBytes)
                out.write(existingBytes, audioOffset, existingBytes.size - audioOffset)
            }
            if (tempFile.renameTo(file)) {
                true
            } else {
                tempFile.copyTo(file, overwrite = true)
                tempFile.delete()
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private suspend fun deleteAudioFromDevice(
        mediaStoreId: Long,
        path: String,
        result: MethodChannel.Result
    ) {
        try {
            val file = File(path)
            var deleted = false
            if (file.exists() && file.delete()) {
                deleted = true
                if (mediaStoreId > 0) {
                    val uri = ContentUris.withAppendedId(
                        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId
                    )
                    try {
                        contentResolver.delete(uri, null, null)
                    } catch (_: Exception) {
                    }
                }
            } else if (mediaStoreId > 0) {
                val uri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId
                )
                try {
                    val rows = contentResolver.delete(uri, null, null)
                    deleted = rows > 0
                } catch (sec: SecurityException) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        val pi = MediaStore.createDeleteRequest(contentResolver, listOf(uri))
                        withContext(Dispatchers.Main) {
                            pendingDeleteResult = result
                            startIntentSenderForResult(
                                pi.intentSender, REQUEST_DELETE_CODE, null, 0, 0, 0
                            )
                        }
                        return
                    }
                }
            }
            withContext(Dispatchers.Main) { result.success(deleted) }
        } catch (_: Exception) {
            withContext(Dispatchers.Main) { result.success(false) }
        }
    }

    private fun renameAudioOnDevice(
        mediaStoreId: Long,
        path: String,
        newName: String
    ): Map<String, Any?> {
        val oldFile = File(path)
        if (!oldFile.exists()) {
            return mapOf("success" to false, "message" to "Original file not found")
        }
        val cleanName = newName.replace(Regex("[\\\\/:*?\"<>|]"), "").trim()
        if (cleanName.isEmpty()) {
            return mapOf("success" to false, "message" to "Invalid file name")
        }
        val ext = oldFile.extension
        val targetFileName = if (ext.isNotEmpty() && !cleanName.endsWith(".$ext", true)) {
            "$cleanName.$ext"
        } else {
            cleanName
        }
        val newFile = File(oldFile.parentFile, targetFileName)
        if (newFile.exists()) {
            return mapOf("success" to false, "message" to "A file with this name already exists")
        }

        return try {
            if (oldFile.renameTo(newFile)) {
                if (mediaStoreId > 0) {
                    val uri = ContentUris.withAppendedId(
                        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId
                    )
                    val cv = ContentValues().apply {
                        put(MediaStore.Audio.Media.DISPLAY_NAME, targetFileName)
                        put(MediaStore.Audio.Media.DATA, newFile.absolutePath)
                    }
                    try {
                        contentResolver.update(uri, cv, null, null)
                    } catch (_: Exception) {
                    }
                }
                MediaScannerConnection.scanFile(
                    this, arrayOf(oldFile.absolutePath, newFile.absolutePath), null, null
                )
                mapOf(
                    "success" to true,
                    "newPath" to newFile.absolutePath,
                    "message" to "File renamed successfully"
                )
            } else {
                mapOf("success" to false, "message" to "Android scoped storage blocked direct rename")
            }
        } catch (e: Exception) {
            mapOf("success" to false, "message" to (e.localizedMessage ?: "Rename failed"))
        }
    }

    private fun getDeviceStorageInfo(): Map<String, Any> {
        val stat = android.os.StatFs(filesDir.absolutePath)
        val totalBytes = stat.totalBytes
        val freeBytes = stat.availableBytes
        return mapOf(
            "totalBytes" to totalBytes,
            "freeBytes" to freeBytes
        )
    }

    // =========================================================================
    // NATIVE ANDROID AUDIO EFFECTS (EQUALIZER, BASS BOOST, VIRTUALIZER, REVERB, LOUDNESS)
    // =========================================================================

    private fun handleEffectsCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initEffects" -> {
                val sessionId = call.argument<Int>("sessionId") ?: 0
                result.success(initEffects(sessionId))
            }

            "setEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                try {
                    equalizer?.enabled = enabled
                    bassBoost?.enabled = enabled && (bassBoost?.roundedStrength ?: 0) > 0
                    virtualizer?.enabled = enabled && (virtualizer?.roundedStrength ?: 0) > 0
                    presetReverb?.enabled = enabled && currentReverbPreset > 0
                    if (!enabled) loudnessEnhancer?.enabled = false
                    result.success(true)
                } catch (e: Exception) {
                    result.success(false)
                }
            }

            "setBandLevel" -> {
                val band = call.argument<Int>("band") ?: 0
                val levelMb = call.argument<Int>("levelMb") ?: 0
                try {
                    equalizer?.let { eq ->
                        if (band in 0 until eq.numberOfBands) {
                            val min = eq.bandLevelRange[0].toInt()
                            val max = eq.bandLevelRange[1].toInt()
                            eq.setBandLevel(band.toShort(), levelMb.coerceIn(min, max).toShort())
                        }
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "setAllBandLevels" -> {
                val levels = call.argument<List<Int>>("levelsMb") ?: emptyList()
                try {
                    equalizer?.let { eq ->
                        val min = eq.bandLevelRange[0].toInt()
                        val max = eq.bandLevelRange[1].toInt()
                        val count = minOf(eq.numberOfBands.toInt(), levels.size)
                        for (i in 0 until count) {
                            eq.setBandLevel(i.toShort(), levels[i].coerceIn(min, max).toShort())
                        }
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "setBassBoost" -> {
                val strength = (call.argument<Int>("strength") ?: 0).coerceIn(0, 1000)
                val eqEnabled = call.argument<Boolean>("eqEnabled") ?: true
                try {
                    bassBoost?.let { bb ->
                        if (bb.strengthSupported) {
                            bb.setStrength(strength.toShort())
                        }
                        bb.enabled = eqEnabled && strength > 0
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "setVirtualizer" -> {
                val strength = (call.argument<Int>("strength") ?: 0).coerceIn(0, 1000)
                val eqEnabled = call.argument<Boolean>("eqEnabled") ?: true
                try {
                    virtualizer?.let { vz ->
                        if (vz.strengthSupported) {
                            vz.setStrength(strength.toShort())
                        }
                        vz.enabled = eqEnabled && strength > 0
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "setReverb" -> {
                val preset = (call.argument<Int>("preset") ?: 0).coerceIn(0, 6)
                val eqEnabled = call.argument<Boolean>("eqEnabled") ?: true
                try {
                    currentReverbPreset = preset
                    presetReverb?.let { rv ->
                        // EnvironmentalReverb is an insert effect, so it is
                        // actually audible on ExoPlayer's audio session
                        // (PresetReverb is auxiliary and needs attachAuxEffect,
                        // which ExoPlayer never calls -> silent no-op).
                        when (preset) {
                            1 -> { // Small Room
                                rv.roomLevel = (-500).toShort(); rv.roomHFLevel = (-1000).toShort()
                                rv.decayTime = 1100; rv.decayHFRatio = 830.toShort()
                                rv.reflectionsLevel = (-1200).toShort(); rv.reflectionsDelay = 7
                                rv.reverbLevel = (-800).toShort(); rv.reverbDelay = 11
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                            2 -> { // Medium Room
                                rv.roomLevel = (-300).toShort(); rv.roomHFLevel = (-800).toShort()
                                rv.decayTime = 1800; rv.decayHFRatio = 750.toShort()
                                rv.reflectionsLevel = (-900).toShort(); rv.reflectionsDelay = 12
                                rv.reverbLevel = (-400).toShort(); rv.reverbDelay = 18
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                            3 -> { // Large Room
                                rv.roomLevel = (-100).toShort(); rv.roomHFLevel = (-600).toShort()
                                rv.decayTime = 2600; rv.decayHFRatio = 700.toShort()
                                rv.reflectionsLevel = (-700).toShort(); rv.reflectionsDelay = 18
                                rv.reverbLevel = (-100).toShort(); rv.reverbDelay = 25
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                            4 -> { // Medium Hall
                                rv.roomLevel = (-200).toShort(); rv.roomHFLevel = (-500).toShort()
                                rv.decayTime = 3500; rv.decayHFRatio = 650.toShort()
                                rv.reflectionsLevel = (-600).toShort(); rv.reflectionsDelay = 22
                                rv.reverbLevel = 200.toShort(); rv.reverbDelay = 32
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                            5 -> { // Large Hall
                                rv.roomLevel = 0.toShort(); rv.roomHFLevel = (-400).toShort()
                                rv.decayTime = 5000; rv.decayHFRatio = 600.toShort()
                                rv.reflectionsLevel = (-500).toShort(); rv.reflectionsDelay = 30
                                rv.reverbLevel = 500.toShort(); rv.reverbDelay = 45
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                            6 -> { // Plate
                                rv.roomLevel = (-200).toShort(); rv.roomHFLevel = (-200).toShort()
                                rv.decayTime = 2500; rv.decayHFRatio = 900.toShort()
                                rv.reflectionsLevel = (-1500).toShort(); rv.reflectionsDelay = 5
                                rv.reverbLevel = 600.toShort(); rv.reverbDelay = 8
                                rv.diffusion = 1000.toShort(); rv.density = 1000.toShort()
                            }
                        }
                        rv.enabled = eqEnabled && preset > 0
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "setLoudnessEnhancer" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val gainMb = (call.argument<Int>("gainMb") ?: 0).coerceIn(0, 2000)
                try {
                    loudnessEnhancer?.let { le ->
                        le.setTargetGain(gainMb)
                        le.enabled = enabled
                    }
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }

            "releaseEffects" -> {
                releaseEffects()
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    private fun initEffects(sessionId: Int): Map<String, Any?> {
        if (sessionId <= 0) {
            return mapOf("initialized" to false)
        }
        if (currentSessionId == sessionId && equalizer != null) {
            return buildCapabilitiesMap()
        }
        releaseEffects()
        currentSessionId = sessionId

        try {
            equalizer = Equalizer(0, sessionId)
        } catch (_: Exception) {
            equalizer = null
        }

        try {
            bassBoost = BassBoost(0, sessionId)
        } catch (_: Exception) {
            bassBoost = null
        }

        try {
            virtualizer = Virtualizer(0, sessionId)
        } catch (_: Exception) {
            virtualizer = null
        }

        try {
            presetReverb = EnvironmentalReverb(0, sessionId)
        } catch (_: Exception) {
            presetReverb = null
        }

        try {
            loudnessEnhancer = LoudnessEnhancer(sessionId)
        } catch (_: Exception) {
            loudnessEnhancer = null
        }

        return buildCapabilitiesMap()
    }

    private fun buildCapabilitiesMap(): Map<String, Any?> {
        val eq = equalizer
        val bands = eq?.numberOfBands?.toInt() ?: 5
        val minLevel = eq?.bandLevelRange?.get(0)?.toInt() ?: -1500
        val maxLevel = eq?.bandLevelRange?.get(1)?.toInt() ?: 1500
        val centerFreqs = mutableListOf<Int>()
        if (eq != null) {
            for (i in 0 until bands) {
                centerFreqs.add(eq.getCenterFreq(i.toShort()) / 1000) // Hz
            }
        } else {
            centerFreqs.addAll(listOf(60, 230, 910, 3600, 14000))
        }

        return mapOf(
            "initialized" to (eq != null),
            "sessionId" to currentSessionId,
            "numberOfBands" to bands,
            "minLevelMb" to minLevel,
            "maxLevelMb" to maxLevel,
            "centerFreqsHz" to centerFreqs,
            "bassBoostSupported" to (bassBoost?.strengthSupported == true),
            "virtualizerSupported" to (virtualizer?.strengthSupported == true),
            "reverbSupported" to (presetReverb != null),
            "loudnessSupported" to (loudnessEnhancer != null)
        )
    }

    private fun releaseEffects() {
        try {
            equalizer?.release()
        } catch (_: Exception) {
        }
        try {
            bassBoost?.release()
        } catch (_: Exception) {
        }
        try {
            virtualizer?.release()
        } catch (_: Exception) {
        }
        try {
            presetReverb?.release()
        } catch (_: Exception) {
        }
        try {
            loudnessEnhancer?.release()
        } catch (_: Exception) {
        }
        equalizer = null
        bassBoost = null
        virtualizer = null
        presetReverb = null
        loudnessEnhancer = null
        currentSessionId = 0
    }
}

/** Receives taps on the playback notification actions and forwards them
 *  to the Dart audio handler through MainActivity's method channel. */
class PlaybackActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.getStringExtra("playback_action") ?: return
        MainActivity.playbackActionCallback?.invoke(action)
    }
}
