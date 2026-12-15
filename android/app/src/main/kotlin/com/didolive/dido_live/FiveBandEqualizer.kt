 	
package com.didolive.dido_live

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Ecualizador paramétrico de cinco bandas.
 *
 * Procesa PCM Float normalizado [-1, 1].
 * No modifica el audio de captura: debe conectarse exclusivamente
 * a la ruta de reproducción.
 *
 * Bandas centrales: 80, 250, 1000, 4000 y 10000 Hz.
 * Con SAMPLE_RATE de 16000 Hz, la banda de 10000 Hz se deriva
 * como identidad porque excede Nyquist (8000 Hz).
 */
class FiveBandEqualizer(
    sampleRate: Int = 48000,
    channels: Int = 1
) {
    data class Band(
        val frequency: Float,
        val gainDb: Float = 0f,
        val q: Float = 1f
    )

    private data class Coefficients(
        val b0: Double,
        val b1: Double,
        val b2: Double,
        val a1: Double,
        val a2: Double
    )

    private class Biquad {
        var z1 = 0.0
        var z2 = 0.0

        fun process(input: Double, c: Coefficients): Double {
            val output = c.b0 * input + z1
            z1 = c.b1 * input - c.a1 * output + z2
            z2 = c.b2 * input - c.a2 * output
            return output
        }

        fun reset() {
            z1 = 0.0
            z2 = 0.0
        }
    }

    private var rate = sampleRate
    private var channelCount = channels

    private val frequencies = floatArrayOf(
        80f, 250f, 1000f, 4000f, 10000f
    )

    private val gains = FloatArray(5)
    private val qValues = FloatArray(5) { 1f }

    private val filters = Array(channelCount) {
    Array(5) { Biquad() }
}
    private var coefficients = Array(5) {
        createPeakingFilter(frequencies[it], 0f, qValues[it])
    }

    init {
        require(rate > 0)
        require(channelCount > 0)
    }

    @Synchronized
    fun setBandGain(index: Int, gainDb: Float) {
        require(index in 0..4)
        require(gainDb.isFinite())

        gains[index] = gainDb.coerceIn(-12f, 12f)
        updateFilter(index)
    }

    @Synchronized
    fun setBandQ(index: Int, q: Float) {
        require(index in 0..4)
        require(q.isFinite() && q > 0f)

        qValues[index] = q.coerceIn(0.3f, 5f)
        updateFilter(index)
    }

    @Synchronized
    fun setSampleRate(sampleRate: Int) {
        require(sampleRate > 0)
        rate = sampleRate

        for (i in 0..4) {
            updateFilter(i)
        }

        reset()
    }

   @Synchronized
fun reset() {
    filters.forEach { channelFilters ->
        channelFilters.forEach { it.reset() }
    }
}

private fun updateFilter(index: Int) {
    coefficients[index] = createPeakingFilter(
        frequencies[index],
        gains[index],
        qValues[index]
    )
}

    private fun createPeakingFilter(
        frequency: Float,
        gainDb: Float,
        q: Float
    ): Coefficients {
        val nyquist = rate / 2.0
        if (frequency.toDouble() >= nyquist) {
            return Coefficients(1.0, 0.0, 0.0, 0.0, 0.0)
        }

        val f = frequency.toDouble().coerceIn(10.0, nyquist)
        val omega = 2.0 * PI * f / rate
        val alpha = sin(omega) / (2.0 * q)
        val amplitude = 10.0.pow(gainDb / 40.0)

        val b0 = 1.0 + alpha * amplitude
        val b1 = -2.0 * cos(omega)
        val b2 = 1.0 - alpha * amplitude
        val a0 = 1.0 + alpha / amplitude
        val a1 = -2.0 * cos(omega)
        val a2 = 1.0 - alpha / amplitude

        return Coefficients(
            b0 / a0,
            b1 / a0,
            b2 / a0,
            a1 / a0,
            a2 / a0
        )
    }

    /**
     * Procesa un bloque PCM Float intercalado.
     * La cantidad de muestras debe ser múltiplo de canales.
     */
    @Synchronized
    fun process(input: FloatArray): FloatArray {
        require(input.size % channelCount == 0)

        val output = input.copyOf()

        for (channel in 0 until channelCount) {
            for (sampleIndex in channel until output.size step channelCount) {
                var sample = output[sampleIndex].toDouble()

                for (band in 0..4) {
                    sample = filters[channel][band].process(
                        sample,
                        coefficients[band]
                    )
                }

                val safeSample = if (sample.isFinite()) sample else 0.0
                output[sampleIndex] = safeSample.toFloat()
            }
        }

        var peak = 0f
        for (sample in output) {
            peak = maxOf(peak, abs(sample))
        }
        if (peak > 0.98f) {
            val scale = 0.98f / peak
            for (i in output.indices) {
                output[i] = (output[i] * scale).coerceIn(-0.98f, 0.98f)
            }
        }

        return output
    }

    fun getBandGains(): FloatArray = gains.copyOf()

    fun getFrequencies(): FloatArray = frequencies.copyOf()
}
