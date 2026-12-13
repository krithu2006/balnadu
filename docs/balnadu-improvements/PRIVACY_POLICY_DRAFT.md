# BALNADU privacy policy draft

BALNADU is a Jain educational reading app for children and families. Parents manage child profiles and account settings. Guest reading stores progress on the device. A signed-in parent uses Firebase Authentication and Cloud Firestore to sync eligible child profiles, story and comic progress, quizzes, achievements, avatar selections and preferences. Google Sign-In is optional. A picked profile photo stays local. Parent PIN and recovery use secure storage.

Enabled reminders and alerts use local notifications. Parents can export progress and preferences as JSON and request account and associated cloud-data deletion after verifying their sign-in. BALNADU cannot recall exported copies. The Android app excludes app data from system backup and transfer. Signed-in profiles can recover through authorized Firebase synchronization or an eligible manual export.

The owner must complete the legal entity, verified contact, rights and regions, effective date, retention periods and legitimate exceptions. Verify the production SDK inventory and operational behavior. Publish as a public HTML page under separate authorization. A verified HTTPS destination activates the existing About row.

## Account deletion

A parent verifies account ownership before sending a deletion request. A pending request means the server accepted it for processing. If a response is lost, the app displays an unconfirmed state and can check the receipt saved on the initiating device or browser. A server confirmation means the deletion worker finished removing the associated Firestore workspace and Firebase Authentication account. Device cleanup is tracked separately.

The server stores a hashed receipt lookup until its seven-day expiry, measured from request acceptance. The completed private deletion record retains an account identifier and processing timestamps for seven days after completion to block stale writes and support retry safety. Pending jobs are retained until they can finish. Physical removal of expired records depends on the configured Firestore TTL policy. Local receipt and device-cleanup status are stored separately, and the locally saved receipt credential is removed on launch or a subsequent check after its local retention window.

The app clears the affected local account workspace when it verifies the deletion and can reconcile. Other devices need to reconnect and verify the account status. An offline device cannot receive immediate confirmation. BALNADU cannot remotely erase devices that never reconnect or recall backups previously exported to another location. Removed-child markers stay in the account metadata until account deletion to prevent stale devices from restoring a deleted profile.

The policy remains a draft. The operator must define and approve any applicable retention exceptions, such as legally required records, and verify retention for logs, backups and incident records before publication. Review the hosted deletion page and receipt endpoint on the verified production domain before publishing a public link.
