package com.oxro.partner.demo

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

internal class OnboardingLocation(private val activity: Activity) {
    companion object {
        const val REQUEST_CODE = 7710
    }

    private val handler = Handler(Looper.getMainLooper())
    private val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private var pending: MethodChannel.Result? = null
    private var signal: CancellationSignal? = null
    private var listener: LocationListener? = null
    private val timeout = Runnable { finish(null, "Location timed out. Choose your district below.") }

    fun request(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("LOCATION_IN_PROGRESS", "District detection is already in progress.", null)
            return
        }
        pending = result
        if (activity.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), REQUEST_CODE)
            return
        }
        locate()
    }

    fun onPermissionResult(granted: Boolean) {
        if (pending == null) return
        if (granted) locate() else finish(null, "Location permission was denied. Choose your district below.")
    }

    @Suppress("DEPRECATION", "OVERRIDE_DEPRECATION", "MissingPermission")
    private fun locate() {
        try {
            val providers = manager.getProviders(true)
            val provider = listOf(LocationManager.NETWORK_PROVIDER, "fused", LocationManager.GPS_PROVIDER)
                .firstOrNull { it in providers }
            if (provider == null) {
                finish(null, "Turn on device location or choose your district below.")
                return
            }
            handler.postDelayed(timeout, 12_000)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val cancellation = CancellationSignal()
                signal = cancellation
                manager.getCurrentLocation(provider, cancellation, activity.mainExecutor, ::resolve)
            } else {
                val callback = object : LocationListener {
                    override fun onLocationChanged(location: Location) = resolve(location)
                    override fun onProviderEnabled(provider: String) {}
                    override fun onProviderDisabled(provider: String) {
                        finish(null, "Location was turned off. Choose your district below.")
                    }
                    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                }
                listener = callback
                manager.requestSingleUpdate(provider, callback, Looper.getMainLooper())
            }
        } catch (_: Exception) {
            finish(null, "Location is unavailable. Choose your district below.")
        }
    }

    @Suppress("DEPRECATION")
    private fun resolve(location: Location?) {
        val request = pending ?: return
        if (location == null || !Geocoder.isPresent()) {
            finish(null, "Could not detect your district. Choose it below.")
            return
        }
        Thread {
            val names = try {
                val address = Geocoder(activity, Locale.ENGLISH).getFromLocation(
                    location.latitude, location.longitude, 1
                )?.firstOrNull()
                val state = address?.adminArea
                if (state?.equals("Tamil Nadu", ignoreCase = true) == true) {
                    listOfNotNull(address.subAdminArea, address.locality)
                } else {
                    emptyList()
                }
            } catch (_: Exception) {
                emptyList()
            }
            handler.post { if (pending === request) finish(names) }
        }.start()
    }

    private fun finish(names: List<String>?, message: String? = null) {
        val result = pending
        pending = null
        handler.removeCallbacks(timeout)
        signal?.cancel()
        signal = null
        listener?.let(manager::removeUpdates)
        listener = null
        if (names != null) result?.success(names)
        else result?.error("DISTRICT_UNAVAILABLE", message, null)
    }

    fun dispose() = finish(null)
}
