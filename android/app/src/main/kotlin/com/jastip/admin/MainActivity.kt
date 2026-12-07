package com.jastip.admin

import android.Manifest
import android.os.Build
import android.content.pm.PackageManager
import android.provider.ContactsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val contactsChannelName = "jastip_admin/contacts"
    private val contactsPermissionRequestCode = 701
    private var pendingContactsResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            contactsChannelName,
        ).setMethodCallHandler { call, result ->
            if (call.method != "contacts.get") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val permissionGranted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                checkSelfPermission(Manifest.permission.READ_CONTACTS) ==
                PackageManager.PERMISSION_GRANTED
            if (permissionGranted) {
                readContacts(result)
            } else if (pendingContactsResult != null) {
                result.error(
                    "permission_request_in_progress",
                    "Permintaan izin kontak sedang berlangsung.",
                    null,
                )
            } else {
                pendingContactsResult = result
                requestPermissions(
                    arrayOf(Manifest.permission.READ_CONTACTS),
                    contactsPermissionRequestCode,
                )
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != contactsPermissionRequestCode) return

        val result = pendingContactsResult ?: return
        pendingContactsResult = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            readContacts(result)
        } else {
            result.error(
                "contacts_permission_denied",
                "Izin membaca kontak tidak diberikan.",
                null,
            )
        }
    }

    private fun readContacts(result: MethodChannel.Result) {
        try {
            val contactSuggestions = mutableListOf<Map<String, String>>()
            val projection = arrayOf(
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
            )
            contentResolver.query(
                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                projection,
                null,
                null,
                "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} COLLATE LOCALIZED ASC",
            )?.use { cursor ->
                val nameIndex = cursor.getColumnIndexOrThrow(
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                )
                val numberIndex = cursor.getColumnIndexOrThrow(
                    ContactsContract.CommonDataKinds.Phone.NUMBER,
                )
                while (cursor.moveToNext()) {
                    contactSuggestions.add(
                        mapOf(
                            "name" to cursor.getString(nameIndex).orEmpty(),
                            "phoneNumber" to cursor.getString(numberIndex).orEmpty(),
                        ),
                    )
                }
            }
            result.success(contactSuggestions)
        } catch (error: Exception) {
            result.error(
                "contacts_read_failed",
                error.localizedMessage ?: "Kontak tidak dapat dibaca.",
                null,
            )
        }
    }
}
