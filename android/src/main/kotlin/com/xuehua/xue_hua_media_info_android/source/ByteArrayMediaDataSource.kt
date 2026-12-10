package com.xuehua.xue_hua_media_info_android.source

import android.media.MediaDataSource

/**
 * In-memory [MediaDataSource] backed by a [ByteArray].
 * 基于 [ByteArray] 的内存 [MediaDataSource]。
 */
internal class ByteArrayMediaDataSource(
    private val data: ByteArray,
) : MediaDataSource() {
    override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
        if (size <= 0) {
            return 0
        }
        if (position < 0 || position >= data.size) {
            return -1
        }
        val length = minOf(size, data.size - position.toInt())
        System.arraycopy(data, position.toInt(), buffer, offset, length)
        return length
    }

    override fun getSize(): Long = data.size.toLong()

    override fun close() {}
}
