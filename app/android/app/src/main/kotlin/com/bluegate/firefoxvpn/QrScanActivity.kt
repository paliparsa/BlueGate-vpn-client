package com.bluegate.firefoxvpn

import android.app.Activity
import android.content.Intent
import android.graphics.ImageFormat
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.util.Size
import android.view.Surface
import android.view.TextureView
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.common.HybridBinarizer
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Scans one QR code with the back camera (Camera2, built into Android)
 * and ZXing's decoder, then finishes with the text in [EXTRA_TEXT].
 * Backing out finishes canceled. The caller asks for the camera
 * permission first (MainActivity).
 */
class QrScanActivity : Activity() {
    private var thread: HandlerThread? = null
    private var handler: Handler? = null
    private var camera: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var reader: ImageReader? = null
    private val done = AtomicBoolean(false)
    private val decoder = MultiFormatReader().apply {
        setHints(
            mapOf(
                DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
                DecodeHintType.TRY_HARDER to true,
            ),
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val view = TextureView(this)
        setContentView(view)
        view.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
            override fun onSurfaceTextureAvailable(
                surface: SurfaceTexture,
                width: Int,
                height: Int,
            ) = openCamera(surface)

            override fun onSurfaceTextureSizeChanged(
                surface: SurfaceTexture,
                width: Int,
                height: Int,
            ) = Unit

            override fun onSurfaceTextureDestroyed(surface: SurfaceTexture) = true

            override fun onSurfaceTextureUpdated(surface: SurfaceTexture) = Unit
        }
    }

    private fun openCamera(texture: SurfaceTexture) {
        thread = HandlerThread("qr-scan").apply { start() }
        handler = Handler(thread!!.looper)
        val manager = getSystemService(CameraManager::class.java)
        val id = manager.cameraIdList.firstOrNull { cameraId ->
            manager.getCameraCharacteristics(cameraId)
                .get(CameraCharacteristics.LENS_FACING) ==
                CameraCharacteristics.LENS_FACING_BACK
        } ?: manager.cameraIdList.firstOrNull()
        if (id == null) {
            finish()
            return
        }
        val sizes = manager.getCameraCharacteristics(id)
            .get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            ?.getOutputSizes(ImageFormat.YUV_420_888)
            ?.filter { it.width <= 1920 && it.height <= 1920 }
            ?.maxByOrNull { it.width * it.height }
            ?: Size(1280, 720)
        texture.setDefaultBufferSize(sizes.width, sizes.height)
        reader = ImageReader.newInstance(
            sizes.width, sizes.height, ImageFormat.YUV_420_888, 2,
        ).apply {
            setOnImageAvailableListener({ r -> decode(r) }, handler)
        }
        try {
            @Suppress("MissingPermission") // MainActivity asked first.
            manager.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onOpened(device: CameraDevice) {
                    camera = device
                    startPreview(device, Surface(texture))
                }

                override fun onDisconnected(device: CameraDevice) {
                    device.close()
                    finish()
                }

                override fun onError(device: CameraDevice, error: Int) {
                    device.close()
                    finish()
                }
            }, handler)
        } catch (e: Exception) {
            finish()
        }
    }

    private fun startPreview(device: CameraDevice, preview: Surface) {
        val targets = listOf(preview, reader!!.surface)
        @Suppress("DEPRECATION") // createCaptureSession(list) pre-API 28 form.
        device.createCaptureSession(
            targets,
            object : CameraCaptureSession.StateCallback() {
                override fun onConfigured(s: CameraCaptureSession) {
                    session = s
                    val request = device
                        .createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW)
                        .apply {
                            targets.forEach { addTarget(it) }
                            set(
                                CaptureRequest.CONTROL_AF_MODE,
                                CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE,
                            )
                        }
                        .build()
                    try {
                        s.setRepeatingRequest(request, null, handler)
                    } catch (e: Exception) {
                        finish()
                    }
                }

                override fun onConfigureFailed(s: CameraCaptureSession) = finish()
            },
            handler,
        )
    }

    /** One frame: the Y plane is all ZXing needs. */
    private fun decode(reader: ImageReader) {
        val image = try {
            reader.acquireLatestImage()
        } catch (e: Exception) {
            null
        } ?: return
        try {
            if (done.get()) return
            val plane = image.planes[0]
            val buffer = plane.buffer
            val rowStride = plane.rowStride
            val width = image.width
            val height = image.height
            val data = ByteArray(rowStride * height)
            buffer.get(data, 0, minOf(data.size, buffer.remaining()))
            val source = PlanarYUVLuminanceSource(
                data, rowStride, height, 0, 0, width, height, false,
            )
            val text = try {
                decoder.decodeWithState(BinaryBitmap(HybridBinarizer(source))).text
            } catch (e: Exception) {
                null
            } finally {
                decoder.reset()
            }
            if (text != null && done.compareAndSet(false, true)) {
                setResult(RESULT_OK, Intent().putExtra(EXTRA_TEXT, text))
                finish()
            }
        } finally {
            image.close()
        }
    }

    override fun onDestroy() {
        session?.close()
        camera?.close()
        reader?.close()
        thread?.quitSafely()
        super.onDestroy()
    }

    companion object {
        const val EXTRA_TEXT = "qr_text"
    }
}
