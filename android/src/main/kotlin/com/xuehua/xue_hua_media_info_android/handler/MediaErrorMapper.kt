package com.xuehua.xue_hua_media_info_android.handler

import com.xuehua.xue_hua_media_info_android.FlutterError
import java.io.FileNotFoundException
import java.io.IOException

/**
 * Maps platform I/O and parsing exceptions to structured [FlutterError] codes.
 * 将平台 I/O 与解析异常映射为结构化 [FlutterError] 错误码。
 */
internal object MediaErrorMapper {
    inline fun <T> runMedia(block: () -> T): T {
        try {
            return block()
        } catch (error: FlutterError) {
            throw error
        } catch (error: FileNotFoundException) {
            throw FlutterError("notFound", error.message ?: "File not found.", null)
        } catch (error: IOException) {
            throw FlutterError("io", error.message ?: "I/O failed.", null)
        } catch (error: Exception) {
            throw FlutterError("malformed", error.message ?: "Unable to read media.", null)
        }
    }
}
