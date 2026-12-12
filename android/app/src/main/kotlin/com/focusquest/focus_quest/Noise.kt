package com.focusquest.focus_quest

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import kotlin.random.Random

/** Generated campfire sound: soft brown noise with random crackles. */
object Noise {
    private var track: AudioTrack? = null

    private val handler = Handler(Looper.getMainLooper())

    /** Plays until stopped, or for [millis] even if the app screen is gone. */
    fun start(millis: Long) {
        handler.removeCallbacksAndMessages(null)
        handler.postDelayed({ stop() }, millis)
        if (track != null) return
        val rate = 22050
        val samples = ShortArray(rate * 8)
        var level = 0.0
        var crackle = 0.0
        for (i in samples.indices) {
            level = (level + (Random.nextDouble() * 2 - 1) * 0.02) * 0.995
            if (Random.nextInt(rate / 6) == 0) crackle = Random.nextDouble() * 0.35
            crackle *= 0.985
            val v = level * 0.9 + crackle * (Random.nextDouble() * 2 - 1)
            samples[i] = (v.coerceIn(-1.0, 1.0) * 14000).toInt().toShort()
        }
        track = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            .setAudioFormat(
                AudioFormat.Builder().setSampleRate(rate).setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()
            )
            .setTransferMode(AudioTrack.MODE_STATIC)
            .setBufferSizeInBytes(samples.size * 2)
            .build().apply {
                write(samples, 0, samples.size)
                setLoopPoints(0, samples.size, -1)
                play()
            }
    }

    fun stop() {
        handler.removeCallbacksAndMessages(null)
        track?.release()
        track = null
    }
}
