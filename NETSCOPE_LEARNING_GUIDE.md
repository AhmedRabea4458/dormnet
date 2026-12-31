# NetScope — دليل التعلّم الكامل

> الدليل ده مبني على الكود الحالي للمشروع، مش على تقارير قديمة.
> الهدف إنك تفهم المشروع كويس وتقدر تعدّل، تصلّح، وتوسّع فيه بنفسك.
> كل أسماء الكلاسات والدوال والملفات والمفاتيح مكتوبة بالإنجليزي زي ما هي في الكود.

---

## المحتويات

1. [نظرة عامة على المشروع](#1-نظرة-عامة-على-المشروع)
2. [مسارات البيانات الكاملة](#2-مسارات-البيانات-الكاملة)
3. [معمارية Flutter](#3-معمارية-flutter)
4. [معمارية Android / Kotlin](#4-معمارية-android--kotlin)
5. [قاعدة البيانات ونموذج البيانات](#5-قاعدة-البيانات-ونموذج-البيانات)
6. [الأربع مشاكل اللي اشتغلنا عليها](#6-الأربع-مشاكل-اللي-اشتغلنا-عليها)
7. [مفاهيم برمجية مهمة في المشروع](#7-مفاهيم-برمجية-مهمة-في-المشروع)
8. [إزاي تصلّح وتتتبّع Bug في NetScope](#8-إزاي-تصلّح-وتتتبّع-bug-في-netscope)
9. [الاختبارات](#9-الاختبارات)
10. [تمارين للمطوّر](#10-تمارين-للمطوّر)
11. [المرجع النهائي](#11-المرجع-النهائي)

---

# 1. نظرة عامة على المشروع

## 1.1 NetScope بيعمل إيه؟

NetScope تطبيق Android مكتوب بـ Flutter، وبيتابع استهلاك بيانات الـ Wi-Fi.

الفكرة الأساسية:

- المستخدم بيدوس **Start** فيبدأ **session**.
- التطبيق بيقرأ عدّادات الـ Wi-Fi من Android كل 3 ثواني.
- بيحسب الفرق بين القراءة الحالية والقراءة السابقة (delta).
- بيجمع الفرق في `download` و `upload`.
- لما المستخدم يوقف، الجلسة بتتسجّل في قاعدة بيانات محلية (Drift / SQLite).
- المستخدم يقدر يصنّف الجلسة على شبكة محفوظة (مثلاً `Dorm WiFi`)، أو يسبها `Unassigned`.
- صفحة History بتعرض الجلسات، وتفلترها بالشبكة والتاريخ، وتعرض Usage Analysis.
- الجلسات الـ `Unassigned` يمكن إعادة تصنيفها (reassign) مع Undo وسجل تغييرات.

**نقطة مهمة جدًا:**

`TrafficStats` بيقيس **كل الـ Wi-Fi interface** (عادة `wlan0`)، مش كل SSID لوحده.
يعني لو الجهاز متصل بـ `Dorm WiFi`، الأرقام دي إجمالي كل الترافيك على الـ Wi-Fi، حتى لو فيه تطبيقات تانية شغالة.
الشبكات المحفوظة في NetScope هي **تصنيف / تنظيم** للجلسات، مش عزل لاستهلاك كل شبكة.

## 1.2 المعمارية باختصار

```text
┌─────────────────────────────────────────────────────────────┐
│                        Flutter UI                           │
│  DashboardPage                    HistoryPage               │
│  MonitoringCard                   Sessions / Usage Analysis │
│  NetworkAssignmentCard            Reassign / Undo / Audit   │
└───────────────────────┬─────────────────────────────────────┘
                        │ listens / calls
┌───────────────────────▼─────────────────────────────────────┐
│ SessionController (ChangeNotifier)                          │
│  - mirrors native state                                     │
│  - 1-second UI ticker                                       │
│  - explicit classification only                             │
└───────────────┬─────────────────────────────┬───────────────┘
                │                             │
┌───────────────▼──────────────┐   ┌──────────▼───────────────┐
│ WifiTrafficService           │   │ Repositories             │
│ MethodChannel com.dormnet/   │   │ NetworksRepository       │
│ device                       │   │ SessionsRepository       │
└───────────────┬──────────────┘   │ ReassignmentRepository   │
                │                  └──────────┬───────────────┘
                │                             │
┌───────────────▼─────────────────────────────▼───────────────┐
│ Drift / SQLite: networks, sessions, reassignment_ops,       │
│ reassignment_items                                          │
└─────────────────────────────────────────────────────────────┘

                Android side (same process)
┌─────────────────────────────────────────────────────────────┐
│ MainActivity (thin)                                         │
│   └── DeviceChannelHandler                                 │
│         ├── MethodChannel contract                          │
│         └── WifiStateReader                                 │
│                                                             │
│ TrafficMonitoringService (Foreground Service)               │
│   ├── Handler + sampleRunnable (every 3 s)                 │
│   ├── ConnectivityManager.NetworkCallback                  │
│   ├── TrafficStats.getRxBytes / getTxBytes ("wlan0")       │
│   ├── SessionCheckpointStore (live checkpoint)             │
│   ├── PendingSessionQueue (completed, not imported yet)     │
│   └── ClassificationNotifier (new Wi-Fi prompt)             │
└─────────────────────────────────────────────────────────────┘
```

## 1.3 مين بيملك إيه؟

| المكوّن | المسؤولية |
|---|---|
| `TrafficMonitoringService` | المصدر الرسمي للترافيك الحي، بداية/نهاية الـ segments، الـ periods، الـ checkpoint، والـ pending queue. |
| `SessionController` | يعكس حالة الـ native في Flutter، يشغّل ticker كل ثانية، ويطلب من الـ native تعديل التصنيف فقط بعد قرار صريح من المستخدم. |
| `WifiTrafficService` | عميل `MethodChannel`، ويحوّل JSON القادم من Kotlin إلى Dart models. |
| `SessionsRepository` | قراءة/كتابة الجلسات في Drift، الاستيراد الـ idempotent، وتجميع الاستهلاك. |
| `NetworksRepository` | إدارة الشبكات المحفوظة (إضافة، تكرار، قراءة). |
| `ReassignmentRepository` | إعادة تصنيف الجلسات في transaction + سجل audit + Undo. |
| `AppDatabase` | تعريف الجداول والـ migrations. |
| `DeviceChannelHandler` | كل عقود الـ MethodChannel في مكان واحد. |
| `WifiStateReader` | قراءة حالة الـ Wi-Fi من الـ service prefs أو live. |
| `PendingSessionQueue` | طابور دائم للجلسات المكتملة، مفتاحه `uuid`. |
| `SessionCheckpointStore` | حفظ الجلسة الحية بعد كل sample. |
| `ClassificationNotifier` | إشعار تصنيف الشبكة، مرة واحدة لكل `periodId`. |

## 1.4 خريطة الملفات المهمة

### Flutter

| الملف | وظيفته |
|---|---|
| `lib/main.dart` | `DormNetApp` و `MaterialApp`. |
| `lib/app_shell.dart` | `IndexedStack` بين Dashboard و History + `NavigationBar`. |
| `lib/features/dashboard/dashboard_page.dart` | شاشة Dashboard، تملك `SessionController`، وتتعامل مع dialogs/sheets والإشعارات. |
| `lib/features/dashboard/session_controller.dart` | عقل الـ Flutter: حالة الجلسة، الـ ticker، التصنيف، الـ sync، والـ recovery. |
| `lib/features/dashboard/widgets/*.dart` | واجهات Dashboard مقسّمة: `MonitoringCard`, `NetworkAssignmentCard`, `NetworkConfirmationCard`, `StatsCard`, `AddNetworkDialog`, `ChooseNetworkSheet`, `UsageOverviewCard`, `confirm_session_network_change.dart`. |
| `lib/features/history/history_page.dart` | شاشة History، التابين، الفلاتر، الاختيار المتعدد، والـ Undo SnackBar. |
| `lib/features/history/widgets/*.dart` | `HistoryFilterBar`, `SessionCard`, `SessionDetailsSheet`, `ReassignSheet`, `ClassificationChangesSheet`, `UsageAnalysisTab`. |
| `lib/core/services/wifi_traffic_service.dart` | `MethodChannel`, `ActiveSessionState`, `WifiStateSnapshot`, `SavedNetworkRef`, `syncPendingSessions`. |
| `lib/core/database/app_database.dart` | Drift schema + migrations. |
| `lib/repositories/sessions_repository.dart` | CRUD + import + filters + usage aggregation. |
| `lib/repositories/networks_repository.dart` | saved networks. |
| `lib/repositories/reassignment_repository.dart` | reassignment + audit + undo. |
| `lib/core/utils/date_filter.dart` | تحويل فلتر التاريخ إلى `startDate/endDate`. |
| `lib/core/utils/formatters.dart` | تنسيق bytes/duration/date/time. |
| `lib/core/widgets/usage_bar_chart.dart` | رسم الاستهلاك اليومي. |
| `lib/models/traffic_snapshot.dart` | snapshot بسيط لقراءة `getWifiTraffic`. |

### Android / Kotlin

| الملف | وظيفته |
|---|---|
| `android/.../MainActivity.kt` | نقطة دخول رقيقة: يركّب `DeviceChannelHandler`، ويوجّه `onNewIntent`. |
| `android/.../DeviceChannelHandler.kt` | كل الـ 18 MethodChannel method + permissions + notification-intent bridge. |
| `android/.../WifiStateReader.kt` | `getWifiState` و `getWifiInfo`. |
| `android/.../TrafficMonitoringService.kt` | Foreground Service، sampling، periods، split/finalize، midnight rotation، notifications. |
| `android/.../SessionCheckpointStore.kt` | كتابة/قراءة/مسح الـ checkpoint. |
| `android/.../PendingSessionQueue.kt` | queue مكتملة، UUID-keyed. |
| `android/.../ClassificationNotifier.kt` | إشعار التصنيف + dedup بالـ period. |
| `android/app/src/main/AndroidManifest.xml` | الصلاحيات وتعريف الـ FGS (`specialUse`). |

### Tests

| الملف | بيحمي إيه |
|---|---|
| `test/support/fake_monitoring_service.dart` | بديل in-memory للـ native service. |
| `test/pending_sync_test.dart` | import idempotent، malformed entries، checkpoint parsing. |
| `test/network_classification_test.dart` | التصنيف، disconnect/reconnect، A→B، assignment safety، recovery. |
| `test/wifi_notification_test.dart` | إشعارات التصنيف والـ UI actions. |
| `test/wifi_detection_test.dart` | `WifiStateSnapshot` و parsing الـ channel. |
| `test/sessions_persistence_test.dart` | CRUD، الفلاتر، تكرار Stop، فشل Start. |
| `test/database_migration_test.dart` | migrations من v1/v2 إلى v4. |
| `test/history_screen_test.dart` | عرض History والفلاتر والتفاصيل. |
| `test/usage_overview_test.dart` | تجميع الاستهلاك حسب الفترات. |
| `test/reassignment_and_usage_analysis_test.dart` | reassignment، undo، period IDs، Usage Analysis. |
| `test/dashboard_network_change_test.dart` | تأكيد تغيير الشبكة أثناء المراقبة. |
| `test/network_change_dialog_test.dart` | نصوص ونتائج dialog تغيير الشبكة. |
| `test/widget_test.dart` | smoke test + إضافة شبكة. |

---

# 2. مسارات البيانات الكاملة

## 2.1 Start Monitoring: من الزرار لحد الـ Foreground Service

### الترتيب الفعلي

```text
MonitoringCard (Start)
  → DashboardPage._startMonitoring()
  → SessionController.startSession()
  → WifiTrafficService.ensurePermissions()
  → WifiTrafficService.startMonitoringService()
  → MethodChannel("com.dormnet/device").invokeMethod("startMonitoringService")
  → DeviceChannelHandler.onMethodCall("startMonitoringService")
  → activity.startForegroundService(Intent ACTION_START)
  → TrafficMonitoringService.onStartCommand()
  → startMonitoring()
  → recoverStaleCheckpoint() [لو فيه checkpoint قديم]
  → beginSession(UUID) [لو الجهاز متصل بـ Wi-Fi]
  → startForegroundCompat()
  → handler.post(sampleRunnable)
```

بعد كده Flutter بيستنى الـ checkpoint:

```text
SessionController._awaitActiveSession()
  → WifiTrafficService.getActiveSession()
  → MethodChannel "getActiveSession"
  → DeviceChannelHandler
  → SessionCheckpointStore.readRaw()
  → دمج readAssignedNetworkId(uuid)
  → JSON إلى Flutter
  → ActiveSessionState.fromJson()
```

### خطوة بخطوة

1. المستخدم بيدوس Start في `MonitoringCard`.
2. `DashboardPage._startMonitoring()` بينادي `_controller.startSession(networkId: _pendingStartNetworkId)`.
3. `SessionController.startSession()`:
   - يتأكد إن مفيش session شغالة أو عملية starting/stopping.
   - يحمّل الشبكات لو لسه فاضية.
   - بينادي `ensurePermissions()` (POST_NOTIFICATIONS و ACCESS_FINE_LOCATION).
   - بينادي `startMonitoringService()`.
4. `DeviceChannelHandler` بيبعت `ACTION_START` للـ service.
5. `TrafficMonitoringService.startMonitoring()`:
   - لو `isRunning` true، بيرجع فورًا (idempotent).
   - بينادي `recoverStaleCheckpoint(this)` لو فيه checkpoint قديم من process مات.
   - بيحدد `isRunning = true`.
   - لو `lastWifiConnected` true: `beginSession(UUID.randomUUID().toString())`.
   - لو مش متصل: `sessionActive = false`، `sessionUuid = ""`، `currentPeriodId = ""`، ويمسح الـ checkpoint. **الخدمة تفضل شغالة** وتستنى الاتصال.
   - بيعمل `startForegroundCompat()`.
   - بيعمل `handler.post(sampleRunnable)`.
6. Flutter بيستنى `getActiveSession()` لمدة قصيرة (25 محاولة × 100ms). لو مفيش session، بيوقف الخدمة كـ cleanup ويرمي `START_FAILED`.
7. لو المستخدم كان مختار network قبل Start، Flutter بينادي `assignSessionNetwork(sessionUuid, networkId)` بعد ما الـ session تظهر.
8. `_handledSsid` بيتظبط عشان ميسألش المستخدم تاني عن نفس الشبكة اللي اختارها.

### ليه `startMonitoring` idempotent؟

لأن `onStartCommand` ممكن تتنادى أكتر من مرة، وممكن `START_STICKY` يعيد تشغيل الخدمة. لو كل نداء يعمل session جديدة، هيبقى عندك sessions مكررة وترافيك مكرر.

---

## 2.2 Traffic Sampling: إزاي Download/Upload بيتحسبوا؟

### المسار

```text
TrafficMonitoringService.sampleRunnable (كل 3 ثواني)
  → rotateSessionAtMidnightIfNeeded()
  → takeSample()
  → safeRx() / safeTx()
  → TrafficStats.getRxBytes("wlan0") / getTxBytes("wlan0")
  → delta = current - baseline
  → accumulatedDownload += deltaRx
  → accumulatedUpload += deltaTx
  → baseline = current
  → writeCheckpoint()
  → updateNotification()
```

وفي Flutter:

```text
SessionController._ticker (كل ثانية)
  → _tick()
  → isMonitoringServiceRunning()
  → getWifiState()
  → getActiveSession()
  → _detectNetworkTransition()
  → _consumeUiAction()
  → notifyListeners()
  → DashboardPage يعيد build
```

### الفرق بين 3 ثواني و 1 ثانية

- الـ **native** بياخد sample كل `SAMPLE_INTERVAL_MS = 3_000L`.
- الـ **Flutter UI** بيتحدّث كل ثانية عشان الـ Duration يبان حي.
- Flutter **مش** بيحسب ترافيك بنفسه. هو بيقرأ `accumulatedDownload` و `accumulatedUpload` من الـ checkpoint.

### مثال delta

| الوقت | `TrafficStats` rx | baseline | delta | accumulated |
|---|---:|---:|---:|---:|
| sample 1 | 1000 | 1000 | 0 | 0 |
| sample 2 | 1600 | 1000 | 600 | 600 |
| sample 3 | 2200 | 1600 | 600 | 1200 |
| sample 4 | 2100 | 2200 | -100 | 1200 (re-anchor) |
| sample 5 | 2600 | 2100 | 500 | 1700 |

لو الـ delta سالب:

```kotlin
if (deltaRx < 0 || deltaTx < 0) {
    baselineRx = rx
    baselineTx = tx
}
```

يعني بنعيد ضبط الـ baseline من غير ما نطرح من الـ accumulated. ده بيحصل لو العدّاد اتصفّر بسبب reboot أو interface toggle.

### `safeRx()` و `safeTx()`

```kotlin
private fun safeRx(): Long {
    val v = TrafficStats.getRxBytes("wlan0")
    return if (v == TrafficStats.UNSUPPORTED.toLong()) 0L else v
}
```

لو الـ device مش بيدعم العدّاد، بيرجع 0 بدل قيمة غريبة.

### `takeSample()` بتحمي إيه؟

```kotlin
private fun takeSample() {
    if (!sessionActive) return
    ...
}
```

لو مفيش session حية (الجهاز فصل Wi-Fi مثلاً)، مفيش أي ترافيك بيتحسب ومفيش checkpoint جديد.

---

## 2.3 Stop Monitoring

### من الـ UI

```text
PopupMenu "Stop monitoring"
  → DashboardPage._stopMonitoring()
  → SessionController.stopSession()
  → WifiTrafficService.stopMonitoringService()
  → MethodChannel "stopMonitoringService"
  → DeviceChannelHandler
  → TrafficMonitoringService.instance?.stopMonitoringNow()
  → stopMonitoring()
```

### من الإشعار

```text
Notification action "Stop"
  → PendingIntent.getService(ACTION_STOP)
  → TrafficMonitoringService.onStartCommand(ACTION_STOP)
  → stopMonitoring()
```

### `stopMonitoring()` بتعمل إيه؟

```kotlin
private fun stopMonitoring() {
    handler.removeCallbacks(sampleRunnable)

    if (!isRunning) {
        detachForeground()
        stopSelf()
        return
    }

    if (sessionActive) {
        takeSample()               // آخر delta
        finalizeCurrentSession()   // نقلها للـ pending queue
    }

    resetSessionState()
    isRunning = false

    cancelClassificationNotification(this)
    classificationNotifier.clearNotifiedPeriod()

    detachForeground()
    stopSelf()
}
```

### بعد كده في Flutter

`SessionController.stopSession()`:

- بيستنى لحد 20 × 50ms إن `isMonitoringServiceRunning()` ترجع false (لو الـ native مش متزامن).
- بيصفّر `_session`، `_elapsed`، `_pendingDetection`، `_handledSsid`، والحالة idle.
- بينادي `_syncPending()` عشان يستورد الجلسة اللي اتكتبت في الـ queue.

### الحمايات

- **Stop مكرر**: لو `isRunning` false، الـ native بيعمل detach و `stopSelf` من غير ما يعمل sample أو finalize تاني.
- **`onDestroy`**: لو الخدمة اتقتلت من بره، فيه fallback:

```kotlin
override fun onDestroy() {
    if (isRunning && sessionActive) {
        takeSample()
        finalizeCurrentSession()
    }
    ...
}
```

- **`finalizeCurrentSession()`** نفسها بتتحقق من `sessionActive` و `sessionUuid`.

---

## 2.4 Wi-Fi Disconnection و Reconnection

### الحالة الطبيعية

```text
Connected + sessionActive = true
        │
        │ onLost(network)
        ▼
onWifiStateChanged(connected = false, ssid = null)
        │
        ├── persistWifiState(false, null)
        ├── writeCheckpoint()
        └── splitCurrentSession(nextPeriodId = "", startNewSession = false)
                ├── takeSample()               // آخر delta
                ├── finalizeCurrentSession()   // لو فيه ترافيك
                └── resetSessionState()         // sessionActive = false
        │
        ▼
Service لسه شغالة، بس مفيش session
```

بعد كده:

- `takeSample()` بترجع فورًا لأن `sessionActive = false`.
- مفيش checkpoint جديد.
- مفيش session جديدة.
- مفيش ترافيك بيتحسب.

### إعادة الاتصال

```text
onCapabilitiesChanged(connected = true, ssid)
  → onWifiStateChanged(true, ssid)
  → newConnection = true
  → nextPeriodId = UUID.randomUUID().toString()
  → splitCurrentSession(nextPeriodId, startNewSession = true)
      → sessionActive = false، فـ beginSession(nextPeriodId)
  → maybeNotifyClassification(ssid)
```

يعني كل اتصال جديد = **connection period** جديد و **session UUID** جديد.

### ليه `lastKnownSsid` مهم؟

Android ممكن يرجع SSID = `null` مؤقتًا (شاشة مقفولة، صلاحية location، سلوك driver).
التسلسل ده:

```text
"Home" → null → "Home"
```

ده **نفس الاتصال**، مش شبكة جديدة.
عشان كده:

```kotlin
if (ssid != null) lastKnownSsid = ssid
if (!connected) lastKnownSsid = null
```

و `ssidChanged` بيتحسب فقط لو `ssid != null && lastKnownSsid != null && ssid != lastKnownSsid`.

### ليه `currentWifiNetwork` مهم؟

في الانتقال من Wi-Fi A إلى Wi-Fi B:

- ممكن `onLost(A)` يوصل **بعد** `onCapabilitiesChanged(B)`.
- لو ردّينا على `onLost(A)` على طول، هنقول "disconnected" والجهاز فعلاً على B.

عشان كده:

```kotlin
override fun onLost(network: Network) {
    if (network != currentWifiNetwork) return
    ...
}
```

### جدول الحالات

| الحالة | `isRunning` | `sessionActive` | فيه checkpoint؟ | فيه ترافيك بيتحسب؟ |
|---|---:|---:|---:|---:|
| Service متوقف | false | false | لا | لا |
| Service شغال، Wi-Fi مفصول | true | false | لا | لا |
| Service شغال، Wi-Fi متصل | true | true | نعم | نعم |
| بعد disconnect | true | false | لا | لا |
| بعد reconnect | true | true | نعم (UUID جديد) | نعم |

---

## 2.5 Midnight Session Rotation

### المشكلة اللي بيحلها

لو session بدأت 11:50 مساءً وخلصت 12:30 صباحًا، من غير rotation هتتسجل كجلسة واحدة بتاريخ يوم البداية. ده بيلخبط فلتر "Today" و Usage Analysis.

### المسار

```text
sampleRunnable (كل 3 ثواني)
  → rotateSessionAtMidnightIfNeeded()
      → firstLocalMidnightAfter(sessionStartMs)
      → لو now >= boundary
      → splitCurrentSession()
          → takeSample()
          → finalizeCurrentSession()   // بالـ periodId الحالي
          → beginSession(currentPeriodId) // UUID جديد
```

### الكود الأساسي

```kotlin
private fun rotateSessionAtMidnightIfNeeded() {
    if (!isRunning || !sessionActive) return

    val boundaryMs = firstLocalMidnightAfter(sessionStartMs)
    if (System.currentTimeMillis() < boundaryMs) return

    splitCurrentSession() // same period id, new session uuid
}
```

```kotlin
private fun firstLocalMidnightAfter(epochMs: Long): Long {
    val calendar = Calendar.getInstance()
    calendar.timeInMillis = epochMs
    calendar.add(Calendar.DAY_OF_YEAR, 1)
    calendar.set(Calendar.HOUR_OF_DAY, 0)
    calendar.set(Calendar.MINUTE, 0)
    calendar.set(Calendar.SECOND, 0)
    calendar.set(Calendar.MILLISECOND, 0)
    return calendar.timeInMillis
}
```

### النتيجة

- الجزء القديم بيتسجل كـ session منتهية بنفس `periodId`.
- الجزء الجديد بيبدأ بـ `sessionUuid` جديد ونفس `periodId`.
- الترافيك القديم ما بيتحسبش مرتين، لأن `takeSample()` بياخد آخر delta قبل الـ split.
- الـ boundary مش محتاج يتخزن؛ بيتحسب من `sessionStartMs` كل مرة. ده بيخليها self-correcting بعد restart أو timezone change.

### ملاحظة مهمة على السلوك الحالي

`beginSession()` بيبدأ segment جديد من غير `networkId`. يعني بعد منتصف الليل الجزء الجديد يبدأ `Unassigned` لحد ما المستخدم يختار شبكة. ده لأن التصنيف مربوط بـ `sessionUuid` القديم.
لو عايز الجزء الجديد يورث تصنيف الجزء القديم، ده **تغيير سلوك** لازم تصممه وتختبره، مش مجرد إصلاح.

---

## 2.6 Session Synchronization: من Android إلى Drift

### المسار الكامل

```text
TrafficMonitoringService.finalizeCurrentSession()
  → PendingSessionQueue.enqueue(entry)
  → checkpointStore.clear()
  → clearAssignedNetworkId(sessionUuid)

Flutter SessionController._syncPending()
  → WifiTrafficService.syncPendingSessions(sessionsRepo)
  → MethodChannel "getPendingSessions"
  → PendingSessionQueue.readRaw()
  → SessionsRepository.importPendingEntries(maps)
  → SessionsRepository.importPendingSession(...)
  → Drift insert
  → processedUuids
  → MethodChannel "removePendingSessions"
  → PendingSessionQueue.remove(uuids)
```

### شكل الـ entry

```json
{
  "uuid": "native-session-uuid",
  "networkName": "Wi-Fi",
  "startTimeMs": 1730000000000,
  "endTimeMs": 1730003600000,
  "durationSeconds": 3600,
  "downloadBytes": 123456,
  "uploadBytes": 65432,
  "totalBytes": 188888,
  "networkId": 3,
  "periodId": "connection-period-uuid"
}
```

### Import الـ idempotent

في `SessionsRepository.importPendingSession()`:

```dart
final existing = await getSessionBySourceUuid(sourceUuid);
if (existing != null) return null;
```

وفي الجدول:

```dart
TextColumn get sourceUuid => text().nullable().unique()();
```

يعني حتى لو الـ entry اتقرأت مرتين، مش هيتعملها صفين.

### التعامل مع الشبكة المحذوفة

لو `networkId` بيشير لشبكة مش موجودة:

```dart
if (network == null) safeNetworkId = null;
```

الجلسة تتدخل `Unassigned`، والترافيك ما بيضيعش.

### الـ entries الناقصة

لو entry ناقصة `startTimeMs` أو `endTimeMs` أو `durationSeconds` أو `downloadBytes` أو `uploadBytes`:

```dart
continue; // تفضل في الـ native queue
```

يعني ما بتتحذفش من الـ queue، وتتحاول تاني في الـ sync الجاي.

### إمتى الـ sync بيحصل؟

- بعد `startSession`.
- بعد `stopSession`.
- في `refresh()`.
- في `_tick()` لما `session.uuid` يتغير (يعني native قفل segment وبدأ واحد جديد).
- بعد assignment.

### ليه ثلاث طبقات حماية من التكرار؟

1. `PendingSessionQueue.enqueue()` بيرفض نفس `uuid`.
2. `Sessions.sourceUuid` unique + `getSessionBySourceUuid()` قبل الإدخال.
3. الـ queue بيتشال منها الـ UUIDs اللي اتعالجت فقط بعد نجاح الاستيراد.

---

## 2.7 Network Classification و Reassignment

### المسار الأول: اكتشاف SSID داخل التطبيق

```text
SessionController._loadWifi()
  → WifiTrafficService.getWifiState()
  → WifiStateReader.read()
      ├── لو الخدمة شغالة: يقرأ KEY_WIFI_STATE من prefs
      └── لو مش شغالة: يقرأ live من ConnectivityManager

SessionController._detectNetworkTransition()
  → WifiDetection(ssid, matchedNetwork)
  → DashboardPage يعرض NetworkConfirmationCard

المستخدم يدوس "Use / Add & use"
  → SessionController.confirmDetectedNetwork() أو addAndConfirmNetwork()
  → SessionController._assignCurrentSession()
      → WifiTrafficService.splitActiveSession()
      → WifiTrafficService.getActiveSession()
      → WifiTrafficService.assignSessionNetwork(uuid, networkId)
      → WifiTrafficService.getActiveSession() // تأكيد
```

### ليه بنعمل split قبل التصنيف؟

عشان الترافيك اللي اتحسب قبل قرار المستخدم **ما يتنسبش** للشبكة الجديدة بأثر رجعي.

```text
segment 1: 10:00–10:30  Unassigned  1000 bytes
  → user confirms "Dorm"
segment 2: 10:30–11:00  Dorm         500 bytes
```

لو ما عملناش split، الـ 1000 bytes هيتحسبوا على `Dorm` غلط.

### المسار الثاني: إشعار التصنيف

```text
TrafficMonitoringService.maybeNotifyClassification(ssid)
  → ClassificationNotifier.maybeNotify(ssid, periodId, sessionUuid)

المستخدم يدوس "Add new" أو "Choose network"
  → PendingIntent → MainActivity
  → DeviceChannelHandler.handleOpenIntent(intent)
  → payload {type: "open_add_network"|"open_choose_network", ssid, periodId}
  → deliverAction(payload)
      ├── Flutter attached: channel.invokeMethod("uiAction", payload)
      └── Flutter detached: pendingIntentAction = payload

Flutter SessionController._consumeUiAction()
  → _pendingAddNetworkSsid أو _pendingChooseNetwork
  → DashboardPage يفتح AddNetworkDialog أو ChooseNetworkSheet
  → assignNetworkManually()
```

### حماية الـ period

الإشعار بياخد `periodId` معاه. لما المستخدم يرد متأخر:

```dart
final periodStillCurrent =
    _controller.notificationPeriodId == null ||
    _controller.activeSession?.connectionPeriodId ==
        _controller.notificationPeriodId;
```

لو الـ period اتغير، التطبيق بيفتح الـ dialog لكن **ما بيلمسش** الـ period الجديد.

### المسار الثالث: الاختيار اليدوي من Dashboard

```text
NetworkAssignmentCard Dropdown
  → DashboardPage._handleNetworkSelectionChanged()
  → confirmSessionNetworkChange()
  → SessionController.assignNetworkManually()
  → _assignCurrentSession()
```

قبل Start: الاختيار مجرد `_pendingStartNetworkId`.
أثناء المراقبة: الاختيار بيعمل split ويطلب تأكيد.

### المسار الرابع: Reassignment من History

```text
HistoryPage: تحديد sessions غير مصنّفة
  → showReassignSheet()
  → ReassignmentRepository.reassignSessions()
      → _db.transaction()
          → تحقق من الشبكة
          → تحقق إن كل الجلسات موجودة وغير مصنّفة
          → إدخال ReassignmentOps
          → لكل session: إدخال ReassignmentItems + تحديث networkId فقط
  → SnackBar مع Undo
  → undoOperation(opId)
      → transaction
      → استرجاع previousNetworkId فقط لو current == newNetworkId
      → تسجيل undoneAt
```

**قاعدة أساسية:** إعادة التصنيف بتغيّر `Sessions.networkId` فقط.
`downloadBytes` و `uploadBytes` و `totalBytes` و `startTime` و `endTime` و `durationSeconds` **ما بتتلمسش أبدًا**.

---

# 3. معمارية Flutter

## 3.1 الطبقات

```text
UI (Pages + Widgets)
  │  setState / callbacks
  ▼
SessionController (ChangeNotifier)
  │  async calls
  ▼
WifiTrafficService ──────► MethodChannel ──────► Kotlin
  │
  ▼
Repositories
  │
  ▼
AppDatabase (Drift)
```

## 3.2 Dashboard

`DashboardPage` هي `StatefulWidget` ومعاها `WidgetsBindingObserver`.

مسؤولياتها:

- تعمل `SessionController` وتمرر له repositories.
- تسمع `_controller.addListener(_onControllerUpdate)`.
- تعمل `initialize()` أول ما تفتح.
- تعمل `refresh()` لما التطبيق يرجع `resumed`.
- تعرض `MonitoringCard` و `NetworkAssignmentCard` و `StatsCard`.
- تعرض `NetworkConfirmationCard` لو فيه `pendingDetection`.
- تفتح `AddNetworkDialog` / `ChooseNetworkSheet` من إشعارات الـ native.
- تحمّل `UsageOverviewCard` من `SessionsRepository`.

### `_onControllerUpdate()`

```dart
void _onControllerUpdate() {
  if (!mounted) return;
  setState(() {});
  if (!_controller.isActive && !_controller.isBusy) {
    _loadOverview();
  }
  ...
}
```

- `setState` يعيد بناء الواجهة.
- لو مفيش session نشطة، يعيد تحميل الـ overview.
- لو فيه `pendingAddNetworkSsid` أو `pendingChooseNetwork`، يفتح الـ dialog/sheet مرة واحدة باستخدام `_addDialogOpen` و `_chooseSheetOpen`.

### `IndexedStack`

`AppShell` بيستخدم `IndexedStack`:

```dart
body: IndexedStack(
  index: _currentIndex,
  children: [
    DashboardPage(...),
    HistoryPage(...),
  ],
),
```

معناه إن الصفحتين بيتحفظوا في الذاكرة. الـ Dashboard ما بتتعملش من الصفر كل مرة تروح History وترجع.

## 3.3 SessionController

### الحالة اللي بيملكها

| الحقل | معناه |
|---|---|
| `_status` | `idle` / `active` / `error`. |
| `_session` | `ActiveSessionState` من الـ native checkpoint. |
| `_elapsed` | `DateTime.now() - session.startTime`. |
| `_wifi` | `WifiStateSnapshot` (connected + ssid). |
| `_networks` | قائمة الشبكات المحفوظة. |
| `_pendingDetection` | SSID مستني قرار المستخدم. |
| `_handledSsid` | SSID اتعرض/اتقرر في الـ period الحالي. |
| `_pendingAddNetworkSsid` | SSID جاي من إشعار "Add new". |
| `_pendingChooseNetwork` | إشعار "Choose network" اتضغط. |
| `_notificationPeriodId` | period الإشعار اللي اتضغط. |
| `_ticker` | `Timer.periodic(1s)`. |

### Flutter flags

```dart
bool _initializing = false;
bool _starting = false;
bool _stopping = false;
bool _assigning = false;
bool _ticking = false;
bool _disposed = false;
```

دي مش مجرد تفاصيل؛ هي اللي بتمنع:

- عمليتين Start في نفس الوقت.
- Stop أثناء Start.
- أكثر من ticker.
- تغييرين تصنيف متزامنين.
- `notifyListeners()` بعد `dispose()`.

### الـ public API

| Method | وظيفتها |
|---|---|
| `initialize()` | تحميل الشبكات + `refresh()`. |
| `refresh()` | إعادة قراءة حالة الـ native (عند resume). |
| `startSession({int? networkId})` | بدء المراقبة. |
| `stopSession()` | إيقاف + استيراد. |
| `confirmDetectedNetwork(Network)` | تأكيد شبكة مكتشفة. |
| `assignNetworkManually(Network?)` | اختيار يدوي / إلغاء تصنيف. |
| `continueUnassigned()` | تجاهل الاقتراح. |
| `addNetwork(String)` | إضافة شبكة. |
| `addAndConfirmNetwork(String)` | إضافة + استخدام. |
| `reloadNetworks()` | تحديث قائمة الشبكات. |

### `_tick()`

كل ثانية:

```dart
Future<void> _tick() async {
  if (_disposed || _ticking || _stopping || _assigning) return;
  if (_status != SessionStatus.active) return;

  _ticking = true;
  try {
    final running = await _service.isMonitoringServiceRunning();
    if (!running) {
      _session = null;
      _elapsed = Duration.zero;
      _pendingDetection = null;
      _handledSsid = null;
      _status = SessionStatus.idle;
      _stopTicker();
      await _syncPending();
      return;
    }

    await _loadWifi();
    final previousUuid = _session?.uuid;
    final session = await _service.getActiveSession();
    if (session != null) {
      _session = session;
      _elapsed = DateTime.now().difference(session.startTime);

      if (previousUuid != null && previousUuid != session.uuid) {
        await _syncPending();
      }
    }

    _detectNetworkTransition();
    await _consumeUiAction();
  } finally {
    _ticking = false;
    if (!_disposed) _notify();
  }
}
```

**ملاحظة مهمة:** لو الخدمة شغالة لكن `getActiveSession()` رجّع `null` (مثلاً بعد فصل Wi-Fi)، الكود الحالي **ما بيصفّرش** `_session`. يعني الواجهة ممكن تفضل عارضة آخر segment مؤقتًا لحد إعادة الاتصال. لو بتشتغل على bug في السلوك ده، ابدأ من هنا.

## 3.4 WifiTrafficService

`WifiTrafficService` هو الحد الوحيد بين Flutter و Kotlin.

```dart
class WifiTrafficService {
  static const _channel = MethodChannel('com.dormnet/device');
  ...
}
```

### الدوال ومقابلها في Kotlin

| Dart | MethodChannel | Kotlin |
|---|---|---|
| `getSnapshot()` | `getWifiTraffic` | `DeviceChannelHandler.getWifiTraffic()` |
| `startMonitoringService()` | `startMonitoringService` | يبدأ `ACTION_START` |
| `stopMonitoringService()` | `stopMonitoringService` | `stopMonitoringNow()` |
| `isMonitoringServiceRunning()` | `isMonitoringServiceRunning` | `TrafficMonitoringService.isRunning` |
| `getWifiState()` | `getWifiState` | `WifiStateReader.read()` |
| `getActiveSession()` | `getActiveSession` | `SessionCheckpointStore.readRaw()` |
| `assignSessionNetwork()` | `assignSessionNetwork` | `writeAssignedNetworkId()` |
| `splitActiveSession()` | `splitActiveSession` | `splitSessionNow()` |
| `recoverStaleSession()` | `recoverStaleSession` | `recoverStaleCheckpoint()` |
| `ensurePermissions()` | `ensurePermissions` | `ensurePermissions()` |
| `setSavedNetworks()` | `setSavedNetworks` | `writeSavedNetworks()` |
| `consumeUiAction()` | `consumeUiAction` | `pendingIntentAction` / `consumeUiAction()` |
| `cancelClassificationNotification()` | `cancelClassificationNotification` | `cancelClassificationNotification()` |
| `syncPendingSessions()` | `getPendingSessions` + `removePendingSessions` | `PendingSessionQueue` |

## 3.5 Repositories

### `NetworksRepository`

- `getAllNetworks()`: كل الشبكات أبجديًا.
- `watchAllNetworks()`: stream (موجود لكن الواجهات الحالية بتستخدم Future).
- `getNetworkById(id)`.
- `addNetwork(rawName)`:
  - trim.
  - يرفض الفاضي.
  - يمنع التكرار case-insensitive.
  - يعالج `UNIQUE` constraint كـ `DuplicateNetworkException`.

### `SessionsRepository`

- `saveSession(...)`: للحفظ المباشر من Flutter (مش مسار الـ native الأساسي).
- `getAllSessions()` / `watchAllSessions()`.
- `getSessionsWithNetworks(...)`: left join مع `networks` + فلاتر.
- `getSessionsByNetwork(id)`.
- `getSessionById(id)`.
- `getSessionBySourceUuid(uuid)`.
- `getUsageOverview(...)`: مجموع download/upload/total.
- `getDailyUsage(...)`: تجميع باليوم المحلي حسب `startTime`.
- `getUsageAnalysis(...)`: totals + session count + daily buckets.
- `importPendingSession(...)`: idempotent import.
- `importPendingEntries(...)`: batch import + processed UUIDs.

### `ReassignmentRepository`

- `reassignSessions({sessionIds, targetNetworkId})`: transaction.
- `undoOperation(operationId)`: transaction.
- `undoLatest()`: آخر عملية مش متتراجعة.
- `getHistory({limit})`: سجل التغييرات.

## 3.6 State Management: إيه المستخدم فعلًا؟

المشروع **مش** مستخدم Provider أو Riverpod أو Bloc.

المستخدم:

1. `ChangeNotifier` في `SessionController`.
2. `setState` في `DashboardPage` و `HistoryPage`.
3. `FutureBuilder` في `ClassificationChangesSheet`.
4. constructor injection بسيط.

### ليه الاختيار ده منطقي هنا؟

- التطبيق صغير: شاشتين أساسيتين.
- الحالة الحقيقية للترافيك عند الـ native، مش عند Flutter.
- `SessionController` مجرد جسر + state للـ UI.
- الاختبار سهل لأن كل dependency لها default ويمكن استبدالها:

```dart
SessionController({
  WifiTrafficService? service,
  NetworksRepository? networksRepo,
  SessionsRepository? sessionsRepo,
})  : _service = service ?? WifiTrafficService(),
      _networksRepo = networksRepo ?? NetworksRepository(),
      _sessionsRepo = sessionsRepo ?? SessionsRepository();
```

في الاختبار:

```dart
controller = SessionController(
  service: fake,
  networksRepo: networksRepo,
  sessionsRepo: sessionsRepo,
);
```

### التواصل بين الأجزاء

```text
User action
  → Widget callback
  → SessionController method
  → WifiTrafficService / Repository
  → نتيجة / خطأ
  → _notify()
  → DashboardPage.setState()
  → rebuild
```

والـ native بيبعت حدث عكسي:

```text
Notification action
  → DeviceChannelHandler.deliverAction()
  → channel.invokeMethod("uiAction", payload)
  → SessionController._consumeUiAction()
```

## 3.7 قرارات تصميم مهمة بأمثلة

| القرار | مثال من الكود | ليه |
|---|---|---|
| Native هو المصدر | `getActiveSession()` يقرأ checkpoint | Flutter ممكن يتقفل، والـ service يفضل شغال. |
| Flutter ما بيحسبش ترافيك | `downloadBytes => _session?.accumulatedDownload` | منع اختلاف الأرقام بين الطبقتين. |
| التصنيف صريح فقط | `confirmDetectedNetwork` / `assignNetworkManually` | اسم SSID مش تأكيد. |
| split قبل التصنيف | `splitActiveSession()` قبل `assignSessionNetwork()` | منع إعادة توزيع ترافيك قديم. |
| UUID لكل segment | `beginSession(UUID.randomUUID())` | idempotency وتتبع دقيق. |
| period منفصل عن session | `currentPeriodId` + `sessionUuid` | اتصال واحد ممكن يحتوي أكثر من segment. |
| Stop متزامن | `stopMonitoringNow()` | يضمن اكتمال الجلسة قبل import. |
| IndexedStack | `app_shell.dart` | الحفاظ على حالة الصفحتين. |

---

# 4. معمارية Android / Kotlin

## 4.1 `MainActivity` — رقيقة عن قصد

```kotlin
class MainActivity : FlutterActivity() {
    private var channelHandler: DeviceChannelHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channelHandler = DeviceChannelHandler(
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger,
        ).also {
            it.attach()
            it.handleOpenIntent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        channelHandler?.handleOpenIntent(intent)
    }

    override fun onDestroy() {
        channelHandler?.detach()
        channelHandler = null
        super.onDestroy()
    }
}
```

مسؤولياتها:

- إنشاء `DeviceChannelHandler` وربطه بالـ `BinaryMessenger`.
- تمرير `Intent` اللي فتح التطبيق (cold start).
- تمرير `onNewIntent` (التطبيق مفتوح بالفعل).
- فصل الـ handler عند `onDestroy`.

**مش** مسؤوليتها: الـ MethodChannel methods، الصلاحيات، قراءة Wi-Fi، أو تشغيل الـ service.

## 4.2 `DeviceChannelHandler`

### دورة الحياة

```kotlin
fun attach() {
    val ch = MethodChannel(messenger, CHANNEL)
    channel = ch
    TrafficMonitoringService.setUiActionListener { payload -> deliverAction(payload) }
    ch.setMethodCallHandler(this)
}

fun detach() {
    TrafficMonitoringService.setUiActionListener(null)
    channel?.setMethodCallHandler(null)
    channel = null
}
```

### الـ 18 method

| Group | Methods |
|---|---|
| Platform | `getPlatformVersion` |
| Traffic | `getWifiTraffic` |
| Permissions | `ensurePermissions` |
| Saved networks | `setSavedNetworks` |
| Notifications | `cancelClassificationNotification` |
| UI actions | `consumeUiAction` |
| Service | `startMonitoringService`, `stopMonitoringService`, `isMonitoringServiceRunning` |
| Live session | `splitActiveSession`, `assignSessionNetwork`, `getActiveSession`, `recoverStaleSession` |
| Pending queue | `getPendingSessions`, `removePendingSessions`, `clearPendingSessions` |
| Wi-Fi | `getWifiState`, `getWifiInfo` |

### `pendingIntentAction` و `deliverAction`

```kotlin
private fun deliverAction(payload: String) {
    val ch = channel
    if (ch == null) {
        pendingIntentAction = payload
    } else {
        ch.invokeMethod("uiAction", payload)
    }
}
```

- لو Flutter attached: الحدث يروح فورًا.
- لو مش attached: يتحفظ لحد `consumeUiAction`.

### `handleOpenIntent`

بيحوّل `ACTION_OPEN_ADD_NETWORK` أو `ACTION_CHOOSE_NETWORK` إلى JSON:

```json
{"type":"open_add_network","ssid":"DormNet","periodId":"..."}
```

أو:

```json
{"type":"open_choose_network","ssid":"DormNet","periodId":"..."}
```

وبعدها:

- يلغي إشعار التصنيف.
- يحفظ الـ payload في `pendingIntentAction`.
- ينادي `deliverAction`.

### ملاحظات على العقد الحالي

- `getWifiInfo` موجود في Kotlin لكن `WifiTrafficService` في Dart مش بيستدعيه حاليًا. Flutter بيستخدم `getWifiState`.
- `broadcastUiAction()` موجودة في `TrafficMonitoringService` لكن مفيش caller حالي.
- `SessionController._consumeUiAction()` فيها حالات `network_assigned` و `kept_unassigned`، لكن الـ native الحالي بيبعت `open_add_network` و `open_choose_network` فقط.

## 4.3 `WifiStateReader`

### `read()`

```kotlin
fun read(): Map<String, Any?> {
    if (TrafficMonitoringService.isRunning) {
        // اقرأ KEY_WIFI_STATE من SharedPreferences
    }
    // لو الخدمة مش شغالة: اقرأ live من ConnectivityManager
}
```

- أثناء تشغيل الخدمة: الـ prefs هي المرجع، لأن الـ `NetworkCallback` بيكتبها باستمرار.
- بعد توقف الخدمة: القراءة الحية أفضل، لأن القيمة المخزنة ممكن تكون قديمة.

### `readInfo()`

بترجع:

- `connected`.
- `ssid`:
  - `"Not connected"` لو مش متصل.
  - `"Unknown"` لو متصل لكن SSID غير متاح.
  - الاسم لو متاح.

### `readLive()`

```kotlin
val capabilities = manager.getNetworkCapabilities(manager.activeNetwork)
val connected =
    capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
```

وبعدها بتقرأ `WifiInfo` من `transportInfo` وتشيل علامات التنصيص وتتعامل مع `<unknown ssid>`.

## 4.4 `TrafficMonitoringService`

### الثوابت المهمة

```kotlin
const val CHANNEL_ID = "dormnet_traffic_monitoring_channel"
const val CLASSIFICATION_CHANNEL_ID = "dormnet_classification_channel"
const val PREFS_NAME = "dormnet_monitoring_prefs"
const val KEY_CHECKPOINT = "live_checkpoint"
const val KEY_PENDING_SESSIONS = "pending_sessions"
const val KEY_WIFI_STATE = "wifi_state"
const val KEY_ACTIVE_ASSIGNMENT = "active_session_assignment"
const val KEY_SAVED_NETWORKS = "saved_networks"
const val KEY_NOTIFIED_PERIOD = "notified_period"
const val SAMPLE_INTERVAL_MS = 3_000L
```

### الحالة الحية

| الحقل | معناه |
|---|---|
| `isRunning` | الـ service شغالة (مش معناها فيه session). |
| `sessionActive` | فيه segment حي بيتراكم عليه ترافيك. |
| `sessionUuid` | UUID للـ segment الحالي. |
| `currentPeriodId` | هوية فترة الاتصال. |
| `sessionStartMs` | بداية الـ segment. |
| `baselineRx` / `baselineTx` | آخر قراءة عدّاد. |
| `accumulatedDownload` / `accumulatedUpload` | المجموع. |
| `lastWifiConnected` | آخر حالة اتصال. |
| `lastDetectedSsid` | آخر SSID مقروء (ممكن null). |
| `lastKnownSsid` | آخر SSID غير null، لحماية redaction. |
| `currentWifiNetwork` | الشبكة اللي بنتابعها. |

### Thread model

- `Handler(Looper.getMainLooper())` بيشغّل `sampleRunnable` كل 3 ثواني.
- `NetworkCallback` بيتسجل بنفس الـ `handler` عشان callbacks تيجي على main looper.
- `SharedPreferences` عمليات صغيرة ومتكررة، لكن مفيش كتابة إلا لما الحالة تتغير أو بعد sample.

### `onStartCommand`

```kotlin
val action = intent?.action ?: ACTION_START

if (action == ACTION_STOP) {
    stopMonitoring()
    return START_NOT_STICKY
}

if (intent == null) {
    if (!resumeFromCheckpoint()) {
        startMonitoring()
    }
    return START_STICKY
}

startMonitoring()
return START_STICKY
```

- `intent == null` معناها النظام أعاد تشغيل الخدمة بعد موت العملية.
- `resumeFromCheckpoint()` بتحاول ترجع الجلسة من الـ checkpoint.
- لو مفيش checkpoint، تبدأ من جديد.

### `resumeFromCheckpoint()`

- بتقرأ الـ checkpoint.
- لو `uuid` فاضي أو `startTimeMs <= 0` → false.
- لو الجهاز مش متصل (`!lastWifiConnected`) → تعمل `recoverStaleCheckpoint()` وترجع false.
- غير كده:
  - `isRunning = true`
  - `sessionActive = true`
  - ترجع `sessionUuid`، `sessionStartMs`، `accumulated*`، `currentPeriodId`.
  - تعيد ضبط baseline من الـ checkpoint.
  - `writeCheckpoint()`.
  - `startForegroundCompat()`.
  - `handler.post(sampleRunnable)`.

## 4.5 Foreground Service

### ليه Foreground Service؟

عشان المراقبة تكمل والتطبيق مقفول. Android بيسمح بخدمة طويلة الأمد لو ليها notification ظاهر.

### في الـ Manifest

```xml
<service
    android:name=".TrafficMonitoringService"
    android:enabled="true"
    android:exported="false"
    android:foregroundServiceType="specialUse">
    <property
        android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
        android:value="local_wifi_traffic_monitoring" />
</service>
```

### `startForegroundCompat`

```kotlin
if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
    startForeground(
        NOTIFICATION_ID,
        notification,
        ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
    )
} else {
    startForeground(NOTIFICATION_ID, notification)
}
```

### الصلاحيات

- `FOREGROUND_SERVICE`
- `FOREGROUND_SERVICE_SPECIAL_USE`
- `POST_NOTIFICATIONS` (Android 13+)
- `ACCESS_NETWORK_STATE`
- `ACCESS_WIFI_STATE`
- `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` لقراءة SSID

## 4.6 MethodChannel

### Dart side

```dart
static const _channel = MethodChannel('com.dormnet/device');

final result = await _channel.invokeMethod<bool>('startMonitoringService');
```

### Kotlin side

```kotlin
override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
        "startMonitoringService" -> { ... }
        "getActiveSession" -> { ... }
        else -> result.notImplemented()
    }
}
```

### Native → Dart

```kotlin
channel.invokeMethod("uiAction", payload)
```

### أخطاء الـ channel

كل method تقريبًا بترجع `result.error(code, message, null)` عند الفشل. أمثلة:

- `SERVICE_START_FAILED`
- `SERVICE_STOP_FAILED`
- `SESSION_SPLIT_FAILED`
- `ASSIGNMENT_FAILED`
- `CHECKPOINT_READ_FAILED`
- `PENDING_REMOVE_FAILED`
- `WIFI_STATE_READ_FAILED`
- `WIFI_PERMISSION`

Flutter بيستقبلها كـ `PlatformException`.

## 4.7 TrafficStats

```kotlin
TrafficStats.getRxBytes("wlan0")
TrafficStats.getTxBytes("wlan0")
```

- الأرقام تراكمية من آخر reboot (أو من تصفير الـ interface).
- عشان كده بنحسب delta مش القيمة نفسها.
- لو القيمة `TrafficStats.UNSUPPORTED`، بنستخدم 0.

### حدود مهمة

- `wlan0` مش مضمون على كل الأجهزة.
- الأرقام لكل الـ interface، مش لكل تطبيق أو SSID.
- بعض الأجهزة بتصفّر العدّاد عند toggle الـ Wi-Fi.

## 4.8 Checkpoints و Pending Queues

### التدفق

```text
أثناء الجلسة:
  sample → SessionCheckpointStore.write() → KEY_CHECKPOINT

عند الإنهاء:
  finalizeCurrentSession()
    → PendingSessionQueue.enqueue()
    → checkpointStore.clear()
    → clearAssignedNetworkId()

عند الاستيراد:
  Flutter يقرأ queue
    → SessionsRepository.importPendingEntries()
    → removePendingSessions(processedUuids)
```

## 4.9 `PendingSessionQueue`

```kotlin
class PendingSessionQueue(private val context: Context) {
    fun readRaw(): String
    fun enqueue(entry: JSONObject): Boolean
    fun clear()
    fun remove(uuids: Set<String>): Int
}
```

### `enqueue()`

- بيقرأ الـ JSON array.
- بيدور على `uuid` موجود.
- لو موجود → `false`.
- لو جديد → يضيفه ويحفظ.

### `remove()`

- بيشيل فقط الـ UUIDs اللي Flutter أكد إنها اتعالجت.
- أي entry جديدة الـ native ضافها بعد قراءة Flutter تفضل.

### ليه UUID مش timestamp؟

لأن الوقت ممكن يتكرر أو يتغير. الـ UUID هوية ثابتة للـ segment.

## 4.10 `SessionCheckpointStore`

### `write(...)`

بيحفظ:

- `uuid`
- `networkName`
- `startTimeMs`
- `lastCheckpointMs`
- `accumulatedDownload`
- `accumulatedUpload`
- `baselineRx`
- `baselineTx`
- `networkId` (من `readAssignedNetworkId`)
- `ssid`
- `periodId`

### `clear()`

بيمسح `KEY_CHECKPOINT` فقط.

### `readRaw()`

بيرجع JSON string أو `null`. `DeviceChannelHandler.getActiveSession` بيستخدمه وبيضيف `networkId` الحالي.

## 4.11 `ClassificationNotifier`

### `maybeNotify(ssid, periodId, sessionUuid)`

1. لو الجلسة مصنّفة بالفعل → يخرج.
2. يقرأ `KEY_NOTIFIED_PERIOD`.
3. لو نفس `periodId`:
   - لو SSID بقى متاح → `updateSsid` لتحديث النص.
   - يخرج من غير إشعار جديد.
4. غير كده:
   - يقرأ الشبكات المحفوظة.
   - يحاول يطابق SSID مع اسم شبكة.
   - يبني notification.
   - يحفظ `periodId` في `KEY_NOTIFIED_PERIOD`.

### `build(...)`

- لو SSID غير متاح: "New Wi-Fi connection".
- لو فيه match: "Confirm Wi-Fi: ...".
- لو جديد: "New Wi-Fi: ...".
- أزرار: "Add new" و "Choose network".

### `PendingIntent` identity

```kotlin
data = Uri.parse("dormnet://classify/choose")
data = Uri.parse("dormnet://classify/add")
data = Uri.parse("dormnet://classify/open")
```

مهم جدًا: `PendingIntent` بيتفرّق بـ `action + data URI`، مش بالـ extras. لو كل الأزرار نفس الـ URI، ممكن يتحولوا لنفس الـ intent.

## 4.12 Lifecycle و Edge Cases

| الحالة | اللي بيحصل |
|---|---|
| Cold start من إشعار | `MainActivity.handleOpenIntent(intent)` → payload → dialog. |
| التطبيق مفتوح وضغط إشعار | `onNewIntent` → `setIntent` → `handleOpenIntent`. |
| Process مات | `START_STICKY` → `onStartCommand(intent = null)` → `resumeFromCheckpoint()`. |
| Process مات والجهاز offline | `recoverStaleCheckpoint()` → pending → بعدها service شغالة بدون session. |
| Force stop | الخدمة بتقف؛ الـ checkpoint ممكن يتسترجع في التشغيل الجاي عبر `recoverStaleSession`. |
| Start مكرر | `if (isRunning) return` داخل `startMonitoring`. |
| Stop مكرر | `if (!isRunning)` → detach + stopSelf بدون finalize. |
| Wi-Fi A → B | `onLost(A)` متأخر لا يلغي B بسبب `currentWifiNetwork`. |
| SSID redaction | `lastKnownSsid` يمنع split. |
| SSID permission denied | `ssid = null` → الجلسة تفضل Unassigned، والـ native notification هي اللي تسأل. |
| API < 29 | `readSsid()` ترجع null؛ Flutter ممكن يستخدم `getWifiInfo` (لو ضفتها). |
| Counter reset | delta سالب → re-anchor بدون خصم. |
| Midnight | `rotateSessionAtMidnightIfNeeded` → split بنفس period. |
| Timezone change | boundary بيتحسب من `sessionStartMs` بالـ local calendar كل مرة. |
| Empty segment | `splitCurrentSession` بيسقط segment بدون ترافيك بدل ما يسجل صف فاضي. |
| Service killed | `onDestroy` بياخد sample أخير ويعمل finalize لو `sessionActive`. |

---

# 5. قاعدة البيانات ونموذج البيانات

## 5.1 الجداول

```text
┌──────────────┐
│   networks   │
│ id (PK)      │
│ name UNIQUE  │
│ created_at   │
└──────┬───────┘
       │ 1
       │
       │ *
┌──────▼──────────────────────────────┐
│              sessions               │
│ id (PK)                             │
│ network_id (FK → networks.id)       │
│ start_time, end_time                │
│ duration_seconds                    │
│ download_bytes, upload_bytes        │
│ total_bytes                         │
│ source_uuid UNIQUE NULL             │
│ connection_period_id NULL           │
└──────┬──────────────────────────────┘
       │ 1
       │
       │ *
┌──────▼──────────────────┐        ┌─────────────────────────┐
│   reassignment_items    │ *────1 │    reassignment_ops     │
│ id (PK)                 │        │ id (PK)                 │
│ operation_id (FK)       │        │ created_at              │
│ session_id (FK)         │        │ target_network_id (FK)  │
│ previous_network_id     │        │ undone_at NULL          │
│ new_network_id          │        └─────────────────────────┘
└─────────────────────────┘
```

## 5.2 تفاصيل الجداول

### `Networks`

| العمود | النوع | ملاحظات |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | |
| `name` | TEXT NOT NULL UNIQUE COLLATE NOCASE | يمنع التكرار بدون حساسية لحالة الأحرف. |
| `createdAt` | DATETIME | default `currentDateAndTime`. |

### `Sessions`

| العمود | النوع | ملاحظات |
|---|---|---|
| `id` | INTEGER PK | |
| `networkId` | INTEGER NULL | FK → `networks.id`، `ON DELETE SET NULL`. |
| `startTime` | DATETIME | |
| `endTime` | DATETIME | |
| `durationSeconds` | INTEGER | |
| `downloadBytes` | INTEGER | |
| `uploadBytes` | INTEGER | |
| `totalBytes` | INTEGER | |
| `sourceUuid` | TEXT NULL UNIQUE | UUID من الـ native. |
| `connectionPeriodId` | TEXT NULL | هوية فترة الاتصال. |

### `ReassignmentOps`

| العمود | ملاحظات |
|---|---|
| `id` | PK. |
| `createdAt` | default. |
| `targetNetworkId` | FK → networks، `SET NULL`. |
| `undoneAt` | لو العملية اتراجعت. |

### `ReassignmentItems`

| العمود | ملاحظات |
|---|---|
| `id` | PK. |
| `operationId` | FK → ops، `CASCADE`. |
| `sessionId` | FK → sessions، `CASCADE`. |
| `previousNetworkId` | int عادي، مش FK، عشان السجل يفضل بعد حذف الشبكة. |
| `newNetworkId` | int عادي. |

## 5.3 Session UUID

كل segment بياخد `UUID.randomUUID().toString()` في `beginSession()`.

خصائصه:

- فريد.
- بيتغير مع كل segment جديد.
- بيتسجل في `Sessions.sourceUuid`.
- بيستخدم في:
  - `PendingSessionQueue` dedup.
  - `SessionsRepository.getSessionBySourceUuid`.
  - `TrafficMonitoringService.readAssignedNetworkId` / `clearAssignedNetworkId`.

**مش** نفس `connectionPeriodId`.

## 5.4 `periodId` و `connectionPeriodId`

### الفكرة

- **Connection period**: من لحظة الاتصال بشبكة Wi-Fi لحد الفصل أو تغيير SSID.
- **Session segment**: جزء من الترافيك داخل نفس الفترة.

مثال:

| Session | periodId | الوقت | الشبكة | ترافيك |
|---|---|---|---|---:|
| 1 | `P1` | 10:00–10:30 | Unassigned | 1000 |
| 2 | `P1` | 10:30–12:00 | Dorm | 5000 |
| 3 | `P2` | 14:00–15:00 | Dorm | 3000 |
| 4 | `P2` | 15:00–15:10 | Unassigned | 200 |

- 1 و 2 نفس الاتصال، لكن segment 1 قبل التأكيد و segment 2 بعده.
- 3 و 4 اتصال جديد في نفس اليوم.
- فلتر "Dorm" هيعرض 2 و 3 فقط.
- `connectionPeriodId` بيخليك تعرف إن 1+2 نفس الاتصال، و3+4 اتصال تاني.

### إمتى يتغير `periodId`؟

- اتصال جديد → UUID جديد.
- تغيير SSID → UUID جديد.
- فصل → `""` ثم اتصال جديد → UUID جديد.
- split بسبب تأكيد تصنيف أو منتصف الليل → **نفس** `periodId`.

## 5.5 Classification

- `Sessions.networkId` هو `networks.id` من Drift.
- `null` = `Unassigned`.
- الـ native ما بيخمّنش شبكة أبدًا. `KEY_ACTIVE_ASSIGNMENT` بيتكتب فقط من `assignSessionNetwork` بعد قرار مستخدم.
- لو الشبكة اتحذفت، الـ FK بيعمل `SET NULL`، والجلسة ترجع `Unassigned`.
- عند الاستيراد، لو `networkId` مش موجود، `importPendingSession` بتخليها `null` بدل ما ترمي البيانات.

## 5.6 Reassignment

### `reassignSessions`

- بتشتغل داخل `_db.transaction`.
- بتتحقق:
  - فيه session IDs.
  - الشبكة موجودة.
  - كل الجلسات موجودة.
  - كلها `networkId == null`.
- بتعمل:
  - `ReassignmentOps` واحد.
  - `ReassignmentItems` لكل session.
  - تحديث `Sessions.networkId` فقط.

### `undoOperation`

- بتتحقق إن العملية موجودة ومش متتراجعة.
- لكل item:
  - لو الجلسة اتحذفت → skip.
  - لو `session.networkId != item.newNetworkId` → skip (يعني اتغيرت بعد كده).
  - غير كده → ترجع `previousNetworkId`.
- بتسجل `undoneAt`.

**درس مهم:** الـ undo مش "ترجع كل حاجة". هي بتحترم التغييرات اللاحقة.

## 5.7 مثال كامل

```text
1. المستخدم يبدأ جلسة على Dorm WiFi.
2. native: sessionUuid = U1, periodId = P1, networkId = Dorm(2)
3. بعد 30 دقيقة يعمل Stop.
4. finalize:
   {
     uuid: U1,
     networkId: 2,
     periodId: P1,
     downloadBytes: 1000,
     uploadBytes: 500,
     totalBytes: 1500
   }
5. Flutter import → sessions:
   id=1, network_id=2, source_uuid=U1, connection_period_id=P1
6. بعدين المستخدم يعمل reassign لجلسة Unassigned id=2 إلى Dorm:
   reassignment_ops: id=1, target_network_id=2
   reassignment_items: operation_id=1, session_id=2, previous=NULL, new=2
   sessions.id=2.network_id=2
7. Undo:
   session 2.network_id == 2 → يرجع NULL
   ops.undone_at = now
```

## 5.8 Migrations

### `schemaVersion = 4`

```dart
@override
int get schemaVersion => 4;
```

### المسار

| من | إلى | اللي بيحصل |
|---|---|---|
| v1 | v2+ | `if (from < 2)`: `m.createTable(sessions)` بالشكل الحالي. |
| v2 | v3+ | `alterTable(TableMigration(... newColumns: [sourceUuid, connectionPeriodId]))` لأن SQLite مش بتسمح بإضافة `UNIQUE` بـ `ADD COLUMN`. |
| v3 | v4 | `addColumn(sessions, connectionPeriodId)` لأنه nullable TEXT عادي. |
| أي إصدار < 4 | v4 | إنشاء `reassignment_ops` و `reassignment_items`. |

### `beforeOpen`

```dart
beforeOpen: (details) async {
  await customStatement('PRAGMA foreign_keys = ON');
},
```

### ليه `TableMigration`؟

لأن `source_uuid` عليه `UNIQUE`. SQLite بترفض:

```sql
ALTER TABLE sessions ADD COLUMN source_uuid TEXT UNIQUE;
```

فالحل: إنشاء جدول جديد بالشكل المطلوب، نسخ البيانات، واستبدال القديم.

## 5.9 Deduplication

### المستويات

1. **Native queue**
   `PendingSessionQueue.enqueue()` يرفض نفس `uuid`.

2. **Drift**
   `sourceUuid` unique + `getSessionBySourceUuid()` قبل الإدخال.

3. **Queue removal**
   `removePendingSessions(processedUuids)` بعد الاستيراد فقط.

### نتيجة

- إعادة sync لنفس الـ queue لا تكرر الصفوف.
- إعادة finalize لنفس الـ segment لا تضيف entry جديدة.
- استرداد checkpoint قديم مرتين لا يضاعف الجلسة.

---

# 6. الأربع مشاكل اللي اشتغلنا عليها

## 6.1 Undo SnackBar Duration

### الأعراض

بعد reassignment، الـ SnackBar اللي فيه زرار **Undo** كان بيختفي بسرعة أو بيتم استبداله قبل ما المستخدم يلحق يدوس.

### السبب

- الـ SnackBar عنصر مؤقت، مش جزء دائم من الشاشة.
- لو المدة قصيرة أو حصل rebuild/reload في التوقيت الغلط، المستخدم بيخسر فرصة التراجع.
- كمان لو المستخدم دوس Undo أكتر من مرة، ممكن يحصل استدعاء مزدوج.

### الإصلاح الحالي في `history_page.dart`

```dart
messenger.showSnackBar(
  SnackBar(
    content: Text('Reassigned $count session... to $netName.'),
    duration: const Duration(seconds: 4),
    action: SnackBarAction(
      label: 'Undo',
      onPressed: () async {
        if (_undoing) return;
        setState(() => _undoing = true);
        try {
          await _reassignmentRepo.undoOperation(opId);
          await _fetchSessions();
          ...
        } finally {
          if (mounted) setState(() => _undoing = false);
        }
      },
    ),
  ),
);
await _fetchSessions();
```

النقاط المهمة:

- مدة صريحة 4 ثواني.
- عرض الـ SnackBar **قبل** `_fetchSessions()`.
- `_undoing` guard لمنع double-tap.
- `undoOperation` نفسها بترفض التراجع مرتين.
- في حالة الفشل، بيظهر SnackBar تاني بالخطأ.

### الدرس

- الـ Undo الحرج ما يتعتمدش على SnackBar كمصدر الحقيقة.
- العملية نفسها لازم تكون idempotent (وهي كده عبر `undoneAt`).
- أي UI مؤقت لازم يكون له مدة واضحة واختبار.

> ملاحظة: مفيش اختبار حالي بيتحقق من مدة الـ SnackBar نفسها. الاختبارات بتغطي `ReassignmentRepository.undoOperation` لكن مش الـ UI timing.

## 6.2 Wi-Fi Disconnect Behavior

### الأعراض

- الجلسة كانت بتفضل شغالة بعد فصل الـ Wi-Fi.
- الترافيك وقت الانقطاع كان ممكن يتحسب أو يتنسب غلط.
- إعادة الاتصال كانت ممكن تكمل نفس الجلسة القديمة.

### السبب الجذري

الخلط بين:

- **الخدمة شغالة** (`isRunning`).
- **فيه session حية** (`sessionActive`).

لما الاتصال بيقطع، لازم الـ segment يتقفل. لو ما اتقفلش، أي sample بعد كده أو عند إعادة الاتصال هيتم نسبه للجلسة القديمة.

### الإصلاح

1. إضافة `sessionActive` كحالة منفصلة.
2. في `onWifiStateChanged`:
   - `nextPeriodId = ""` عند الفصل.
   - `splitCurrentSession(nextPeriodId = "", startNewSession = false)`.
3. `splitCurrentSession`:
   - بتاخد آخر sample.
   - بتعمل finalize لو فيه ترافيك.
   - `resetSessionState()`.
4. `takeSample()` بترجع فورًا لو `!sessionActive`.
5. إعادة الاتصال:
   - `nextPeriodId = UUID.randomUUID()`.
   - `splitCurrentSession(..., startNewSession = true)`.
   - `beginSession(nextPeriodId)`.

### النتيجة

| الفترة | فيه session؟ | ترافيك؟ |
|---|---|---|
| متصل | نعم | نعم |
| مفصول | لا | لا |
| reconnect | نعم (UUID جديد) | من لحظة الاتصال |

### الدرس

- لازم تفرّق بين "الخدمة شغالة" و "فيه شيء بيتراكم".
- أي مورد (Wi-Fi connection) له بداية ونهاية لازم يكون له state صريح.
- الـ offline period مش session.

## 6.3 Duplicate Unassigned Sessions

### الأعراض

- نفس الجلسة تظهر مرتين في History.
- جلسات `Unassigned` مكررة بعد Stop أو إعادة فتح التطبيق.
- ترافيك مضاعف.

### الأسباب

1. **مسارات finalize متعددة**:
   - Stop من الـ UI.
   - Stop من الإشعار.
   - `onDestroy`.
   - `recoverStaleCheckpoint`.
2. **الـ queue append مش idempotent** في البداية.
3. **SSID redaction**:
   - `"Home" → null → "Home"` كان ممكن يتفسر كشبكة جديدة، فيعمل split ويطلع sessions مكررة/فاضية.
4. **إعادة معالجة نفس checkpoint** بعد process death.

### الإصلاح

1. `PendingSessionQueue.enqueue()` بيدور على `uuid` ويرفض التكرار.
2. `Sessions.sourceUuid` unique.
3. `importPendingSession()` بتتحقق من `getSessionBySourceUuid()` قبل الإدخال.
4. `processedUuids` بتتشال من الـ queue بعد الاستيراد فقط.
5. `finalizeCurrentSession()` بتمسح الـ checkpoint والـ assignment حتى لو الـ entry كانت duplicate.
6. `sessionActive` بيمنع finalize تاني لنفس الـ segment.
7. `lastKnownSsid` بيمنع split بسبب SSID مؤقت null.
8. `recoverStaleCheckpoint()` بتعمل enqueue بنفس `uuid`، فالـ queue بترفض التكرار.

### النتيجة

- كل segment بيتسجل مرة واحدة.
- إعادة المحاولة آمنة.
- الجلسات الفاضية مش بتتسجل.

### الدرس

- **Idempotency** لازم تكون في كل boundary: native queue, DB, import, recovery.
- الهوية لازم تكون UUID، مش وقت أو " هل فيه session؟".
- `null` مش دليل على التغيير.

## 6.4 Midnight Session Rotation

### الأعراض

- جلسة واحدة تمتد على يومين.
- فلتر "Today" و "Yesterday" و Usage Analysis بيعرضوا أرقام غلط.
- الجلسة بتتحسب كلها على يوم البداية.

### السبب

مفيش rotation عند منتصف الليل. الجلسة بتفضل شغالة بنفس `uuid` و `startTime`، والاستعلامات بتعتمد على `startTime` فقط.

### الإصلاح

1. `sampleRunnable` بينادي `rotateSessionAtMidnightIfNeeded()` قبل كل sample.
2. `firstLocalMidnightAfter(sessionStartMs)` بتحسب أول منتصف ليل محلي بعد بداية الجلسة.
3. لو الوقت الحالي >= boundary:
   - `splitCurrentSession()`.
   - الجزء القديم finalize (لو فيه ترافيك).
   - الجزء الجديد `beginSession(currentPeriodId)` بـ UUID جديد.
4. نفس `periodId` بيتحفظ، عشان الاتصال يفضل واحد.

### مثال

| قبل | بعد |
|---|---|
| session U1, P1, 23:50 → 00:30 | session U1, P1, 23:50 → 00:00 |
| | session U2, P1, 00:00 → 00:30 |

### الدرس

- الحدود الزمنية تتشتق من البيانات (`sessionStartMs`) مش من state إضافي.
- استخدم local calendar لو المستخدم بيتعامل مع أيام محلية.
- الـ rotation مش مجرد UI؛ لازم يحصل عند مصدر الترافيك.

> ملاحظة على السلوك الحالي: الجزء الجديد بعد منتصف الليل يبدأ `Unassigned` لأن `beginSession()` بيعمل UUID جديد، والتصنيف مربوط بالـ UUID. لو المستخدم عايز يورث التصنيف، ده قرار سلوك جديد.

> ملاحظة تانية: الـ rotation بيحصل عند أول sample بعد منتصف الليل (كل 3 ثواني)، مش بالضبط 00:00:00. يعني ممكن ثواني قليلة بعد منتصف الليل تتحسب على الجزء القديم، لأن `splitCurrentSession()` بتاخد `takeSample()` قبل ما تقفل الـ segment.

## 6.5 ملخص الأربع مشاكل

| المشكلة | السبب في سطر | الإصلاح في سطر | الدرس |
|---|---|---|---|
| Undo SnackBar | مدة/توقيت مؤقت | 4s + عرض قبل reload + guard | الـ UI المؤقت مش مصدر حقيقة. |
| Disconnect | خلط service running بـ session active | `sessionActive` + reset + period جديد | افصل الحالات. |
| Duplicate sessions | finalize متكرر + SSID redaction | UUID dedup + unique + `lastKnownSsid` | Idempotency في كل طبقة. |
| Midnight | مفيش rotation | `rotateSessionAtMidnightIfNeeded` | اشتق الحدود من البيانات. |

---

# 7. مفاهيم برمجية مهمة في المشروع

## 7.1 ChangeNotifier

`SessionController extends ChangeNotifier`.

```dart
void _notify() {
  if (!_disposed) notifyListeners();
}
```

`DashboardPage`:

```dart
_controller.addListener(_onControllerUpdate);
...
_controller.removeListener(_onControllerUpdate);
_controller.dispose();
```

### ليه؟

- فصل منطق الجلسة عن الـ widgets.
- أي تغيير في الحالة يحدّث الواجهة من غير ما كل widget تعرف التفاصيل.
- سهل الاختبار من غير UI.

## 7.2 Async / Await

كل التعامل مع الـ native والـ DB غير متزامن:

```dart
final started = await _service.startMonitoringService();
final session = await _awaitActiveSession();
```

### نقطة مهمة

`SessionController` بيستخدم flags (`_starting`, `_stopping`, `_assigning`) عشان يمنع العمليات المتزامنة. `await` لوحده مش كفاية لو المستخدم دوس مرتين بسرعة.

## 7.3 MethodChannel

- قناة باسم `com.dormnet/device`.
- Dart بتنادي methods.
- Kotlin بترد بـ `result.success` / `result.error` / `result.notImplemented`.
- Native → Dart عبر `invokeMethod("uiAction", payload)`.

### مثال

```dart
final raw = await _channel.invokeMethod<String>('getActiveSession');
```

```kotlin
"getActiveSession" -> {
    val raw = SessionCheckpointStore(activity).readRaw()
    result.success(raw)
}
```

## 7.4 Foreground Service

خدمة Android طويلة الأمد، ليها notification دائم.

في المشروع:

- `TrafficMonitoringService` بيشتغل كـ `specialUse`.
- الـ notification بيعرض `↓/↑` وزر Stop.
- الخدمة بتفضل شغالة حتى لو التطبيق اتقفل.

## 7.5 Callbacks و Listeners

### `NetworkCallback`

```kotlin
override fun onAvailable(network: Network) { ... }
override fun onCapabilitiesChanged(network, caps) { ... }
override fun onLost(network: Network) { ... }
```

### `uiActionListener`

```kotlin
TrafficMonitoringService.setUiActionListener { payload ->
    deliverAction(payload)
}
```

### `ChangeNotifier`

```dart
_controller.addListener(_onControllerUpdate);
```

## 7.6 Repository Pattern

الـ UI مش بتتعامل مع Drift مباشرة. بتتعامل مع repositories:

```dart
await _sessionsRepo.getUsageOverview(...);
await _networksRepo.addNetwork(name);
await _reassignmentRepo.reassignSessions(...);
```

### الفايدة

- كل SQL/Drift في مكان واحد.
- سهل تعمل mock في الاختبار.
- قواعد العمل (validation, transactions) في طبقة واحدة.

## 7.7 Dependency Injection المستخدم

المشروع مش بيستخدم package DI. بيستخدم constructor injection بسيط:

```dart
SessionsRepository({AppDatabase? db})
    : _db = db ?? AppDatabase.instance;
```

```dart
DashboardPage({
  this.networksRepository,
  this.sessionsRepository,
});
```

### في الاختبار

```dart
db = AppDatabase(NativeDatabase.memory());
repo = SessionsRepository(db: db);
```

### في التطبيق

`AppDatabase.instance` singleton.

## 7.8 UUIDs و Deduplication

### في المشروع

- `sessionUuid`: لكل segment.
- `periodId`: لكل اتصال.
- `sourceUuid` في DB.
- `uuid` في pending queue.

### ليه UUID؟

- فريد حتى لو الوقت اتكرر.
- يشتغل عبر process death.
- يسمح بـ idempotent import.
- يمنع الاعتماد على "هل فيه session؟" أو "نفس الوقت؟".

## 7.9 SharedPreferences و Checkpoints

### المفاتيح

```text
dormnet_monitoring_prefs
  ├── live_checkpoint
  ├── pending_sessions
  ├── wifi_state
  ├── active_session_assignment
  ├── saved_networks
  ├── notified_period
  └── period_counter
```

### ليه SharedPreferences؟

- صغيرة.
- synchronous read تقريبًا.
- مناسبة لحالة بسيطة لازم تفضل بعد موت العملية.
- مش بديل عن DB للبيانات الكبيرة أو الاستعلامات.

### checkpoint vs pending queue

| checkpoint | pending queue |
|---|---|
| جلسة حية. | جلسة مكتملة. |
| يتكتب كل sample. | يتضاف عند finalize. |
| يمسح عند النهاية. | يمسح بعد import. |

## 7.10 Delta-Based Sampling

بدل ما نخزن كل قراءة، بنخزن:

- baseline.
- accumulated.

```text
delta = current - baseline
accumulated += delta
baseline = current
```

### ليه؟

- أرقام `TrafficStats` تراكمية.
- لو خزنا القيمة نفسها كل مرة، كنا هنضاعف الترافيك.
- الـ delta بيعطينا الاستهلاك في الفترة.

## 7.11 State Management

المشروع بيميّز بين:

- **Native state**: `sessionActive`, `sessionUuid`, `currentPeriodId`, counters.
- **Flutter mirrored state**: `_session`, `_wifi`, `_status`.
- **UI transient state**: dialogs, selected sessions, filters.

### قاعدة

الـ UI ما بيغيّرش الـ native state مباشرة. بينادي method، والـ native هو اللي بيقرر.

## 7.12 Transactions

### reassignment

```dart
return _db.transaction(() async {
  ...
});
```

كل التغييرات (ops + items + sessions) بتنجح أو تفشل مع بعض.

### undo

نفس الفكرة: استرجاع + `undoneAt` في transaction واحدة.

### ليه؟

- مفيش عملية نصف مكتملة.
- سجل الـ audit يفضل متسق.
- لو حصل خطأ، البيانات ما تتلغبطش.

---

# 8. إزاي تصلّح وتتتبّع Bug في NetScope

## 8.1 النموذج الذهني

قبل أي bug، اسأل 4 أسئلة:

1. **الخدمة شغالة؟** (`isRunning`)
2. **فيه session حية؟** (`sessionActive`)
3. **فيه period حالية؟** (`currentPeriodId`)
4. **البيانات اتسجلت في Drift ولا لسه في الـ pending queue؟**

الإجابات دي بتحدد الطبقة اللي فيها المشكلة.

## 8.2 خريطة التتبع

| العرض | ابدأ من | بعدين |
|---|---|---|
| Start مش شغال | `DashboardPage._startMonitoring` | `SessionController.startSession` → channel → `DeviceChannelHandler` → `startMonitoring` |
| الأرقام مش بتتحدث | `SessionController._tick` | `getActiveSession` → checkpoint → `takeSample` |
| الأرقام غلط | `TrafficMonitoringService.takeSample` | baseline/delta/counter reset |
| Session مش بتتحفظ | `finalizeCurrentSession` | `PendingSessionQueue` → `syncPendingSessions` → `importPendingEntries` |
| Session مكررة | `PendingSessionQueue.enqueue` | `sourceUuid` + `importPendingSession` + `lastKnownSsid` |
| تصنيف غلط | `_detectNetworkTransition` | `_assignCurrentSession` → split → assign → verify |
| Undo مش شغال | `history_page.dart` | `ReassignmentRepository.undoOperation` |
| إشعار مش بيظهر | `ClassificationNotifier.maybeNotify` | permissions + `periodId` + channel |
| Wi-Fi مش بيتحدث | `onWifiStateChanged` | `NetworkCallback` + `WifiStateReader` |
| Midnight مش بيفصل | `rotateSessionAtMidnightIfNeeded` | `firstLocalMidnightAfter` + `splitCurrentSession` |

## 8.3 ملفات حسب المشكلة

### مشكلة في الترافيك

1. `TrafficMonitoringService.kt`: `takeSample`, `safeRx`, `safeTx`.
2. `SessionCheckpointStore.kt`: هل الـ checkpoint بيتكتب؟
3. `SessionController._tick`: هل بيقرأ الـ checkpoint؟
4. `TrafficStats`: هل الجهاز بيدعم `wlan0`؟

### مشكلة في التصنيف

1. `WifiStateReader.kt`: `connected/ssid`.
2. `SessionController._detectNetworkTransition`: `_handledSsid`.
3. `_assignCurrentSession`: split + assign + verify.
4. `DeviceChannelHandler.assignSessionNetwork`.
5. `TrafficMonitoringService.writeAssignedNetworkId`.

### مشكلة في الـ History

1. `SessionsRepository.getSessionsWithNetworks`.
2. `HistoryFilterBar`.
3. `_fetchSessions`.
4. `SessionWithNetwork.networkName`.

### مشكلة في الـ Undo

1. `history_page.dart`: هل الـ SnackBar ظهر؟
2. `ReassignmentRepository.undoOperation`: هل `undoneAt` null؟
3. هل `session.networkId == item.newNetworkId`؟
4. هل العملية نفسها اتعملت؟

## 8.4 قراءة اللوجز

### Android

```bash
adb logcat -s DormNetWifi
```

الـ tag موجود في:

```kotlin
private const val TAG = "DormNetWifi"
```

رسائل مفيدة:

- `Wi-Fi identity changed ...`
- `Local midnight reached — rotating session ...`
- `Recovered stale checkpoint before starting a new session`
- `Resumed session ... from checkpoint`
- `NetworkCallback registration denied ...`

### Flutter

```bash
flutter logs
```

وفي الكود:

```dart
debugPrint('Loading sessions failed: $e');
debugPrint('Add network failed: $e');
```

### MethodChannel errors

لو شفت `PlatformException`:

- `code` بيقولك الـ native error code.
- `message` فيه تفاصيل.
- ارجع لـ `DeviceChannelHandler` وشوف الـ `result.error` المقابل.

## 8.5 فحص الحالة على الجهاز

### SharedPreferences

لو التطبيق debuggable:

```bash
adb shell run-as com.dormnet.dormnet_mini ls shared_prefs
adb shell run-as com.dormnet.dormnet_mini cat shared_prefs/dormnet_monitoring_prefs.xml
```

هتشوف:

- `live_checkpoint`
- `pending_sessions`
- `wifi_state`
- `active_session_assignment`

### Database

```bash
adb shell run-as com.dormnet.dormnet_mini ls databases
```

ممكن تسحب الملف وتفتحه بـ SQLite browser.

### Service state

```bash
adb shell dumpsys activity services com.dormnet.dormnet_mini
```

## 8.6 اختبار التغييرات

### Flutter

```bash
flutter analyze
flutter test
```

### Kotlin compile

من مجلد `android`:

```bash
.\gradlew.bat :app:compileDebugKotlin
```

### تشغيل على جهاز

```bash
flutter run
```

### سيناريوهات يدوية مهمة

1. Start مع Wi-Fi متصل.
2. Start مع Wi-Fi مفصول، ثم اتصل.
3. Stop من الـ UI.
4. Stop من الإشعار.
5. افصل Wi-Fi أثناء session.
6. غيّر SSID من A إلى B.
7. اقفل التطبيق وارجع.
8. اقتل العملية (من Developer options) وارجع.
9. سيب session تعبر منتصف الليل (أو غيّر وقت الجهاز للاختبار).
10. Reassign + Undo.

## 8.7 إزاي ما تكسرش دورة الحياة

### قبل أي تعديل

- اقرأ `TrafficMonitoringService` الأول.
- حدد هل التغيير في:
  - sampling؟
  - lifecycle؟
  - classification؟
  - persistence؟
- لو التغيير بيلمس `sessionActive` أو `sessionUuid` أو `currentPeriodId`، اختبر كل السيناريوهات.

### قواعد سريعة

- ما تعملش session وأنت offline.
- ما تعملش finalize مرتين.
- ما تنساش `writeCheckpoint()` بعد أي تغيير في الحالة.
- ما تنساش `clearCheckpoint()` بعد finalize/reset.
- ما تخلطش `periodId` بـ `sessionUuid`.
- ما تعتمدش على `ssid != null` كدليل على اتصال جديد.
- ما توقفش الـ service لمجرد تغيير Wi-Fi.
- ما تمسحش pending entries قبل ما تتأكد إنها اتعالجت.

## 8.8 ملاحظات دقيقة على الكود الحالي

دي مش قائمة أخطاء، لكنها سلوكيات موجودة ومهمة تفهمها:

1. `startMonitoringService` بيبعت `networkName`، لكن `TrafficMonitoringService.startMonitoring()` مش بيقرأ `EXTRA_NETWORK_NAME`. الـ `currentNetworkName` بيفضل `"Wi-Fi"`. التصنيف الحقيقي بيتم بـ `networkId`.
2. `broadcastUiAction()` موجودة لكن مفيش caller.
3. `SessionController._consumeUiAction()` بتدعم `network_assigned` و `kept_unassigned`، لكن الـ native الحالي مش بيبعتهم.
4. `HistoryFilterBar` مفيهاش خيار `Unassigned`، رغم إن `getSessionsWithNetworks` بتدعم `unassignedOnly`.
5. `_tick()` و `refresh()` ما بيصفّروش `_session` لو الخدمة شغالة و`getActiveSession()` رجّع `null`.
6. `FakeMonitoringService.setWifi()` بيعمل unassigned segment عند الفصل، بينما الـ native `splitCurrentSession(startNewSession = false)` بيعمل `resetSessionState()` بدون session. ده فرق في الـ test double.
7. `test/history_screen_test.dart` فيه اختبار `AppShell` لسه بيتوقع النص القديم `DormNet Mini`، بينما الـ AppBar الحالي `NetScope`. غالبًا الاختبار ده محتاج تحديث.

---

# 9. الاختبارات

## 9.1 إزاي الاختبارات متبنية

### قاعدة بيانات in-memory

```dart
db = AppDatabase(NativeDatabase.memory());
sessionsRepo = SessionsRepository(db: db);
networksRepo = NetworksRepository(db: db);
```

### Fake native service

```dart
fake = FakeMonitoringService();
controller = SessionController(
  service: fake,
  networksRepo: networksRepo,
  sessionsRepo: sessionsRepo,
);
```

`FakeMonitoringService` بيحاكي:

- `running`.
- `session`.
- `wifi`.
- `pending`.
- `splitActiveSession`.
- `assignSessionNetwork`.
- `syncPendingSessions`.
- `nextUiAction`.

### MethodChannel stubs

```dart
TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
    .setMockMethodCallHandler(channel, handler);
```

## 9.2 جدول الاختبارات

| Group / File | بيحمي إيه | نوع |
|---|---|---|
| `pending_sync_test.dart` | import idempotent، malformed entries، removal، checkpoint parsing، assignment forwarding | unit + channel |
| `network_classification_test.dart` | prompts، manual assign، disconnect/reconnect، A→B، empty sessions، recovery، assignment safety، overlapping changes | controller + repo |
| `wifi_notification_test.dart` | notification UI actions، duplicate periods، reconnect، stale UUID | controller |
| `wifi_detection_test.dart` | `WifiStateSnapshot`، simulated callbacks، channel parsing | unit + channel |
| `sessions_persistence_test.dart` | save/get/filter، repeated stop، failed start، usage filters | repo + controller |
| `history_screen_test.dart` | list، filters، details، empty states، app shell navigation | widget |
| `usage_overview_test.dart` | today/yesterday/7/30/month/custom، empty، live session exclusion | repo |
| `reassignment_and_usage_analysis_test.dart` | period IDs، reassign، undo، usage analysis، tabs | repo + widget |
| `dashboard_network_change_test.dart` | confirmation dialog أثناء المراقبة | widget |
| `network_change_dialog_test.dart` | نصوص ونتائج dialog | widget |
| `database_migration_test.dart` | v1/v2 → v4، UNIQUE، FK، re-open | DB |
| `widget_test.dart` | smoke + add network validation | widget |

## 9.3 أهم الاختبارات اللي بتحمي الـ lifecycle

### `pending_sync_test.dart`

- `malformed entries skipped, good ones imported`
- `duplicate UUID not counted twice`
- `imports entries, keeps malformed ones, removes only processed uuids`
- `re-syncing the same queue does not duplicate imports`
- `repository import is idempotent by sourceUuid`
- `deleted network reference degrades to Unassigned`
- `imported session keeps the confirmed network`

### `network_classification_test.dart`

- `matching saved SSID requires explicit confirmation`
- `unavailable SSID stays Unassigned and never prompts`
- `disconnect and reconnect keeps monitoring and re-prompts`
- `network A -> B closes A and starts a new classification period`
- `a classified switch with no traffic never creates empty sessions`
- `restores running session from the native checkpoint`
- `confirmation always ends the previous segment, even with no traffic`
- `pre-confirmation traffic stays Unassigned and is never re-attributed`
- `a confirmation the native service drops is not reported as assigned`
- `lifecycle refresh does not duplicate the UI timer`
- `overlapping network changes cannot both split the session`

### `database_migration_test.dart`

- `recreates the sessions table and keeps every existing row`
- `adds a UNIQUE constraint on source_uuid`
- `keeps the ON DELETE SET NULL foreign key working`
- `re-opening an upgraded database does not migrate again`
- `creates the sessions table with source_uuid and keeps networks`

## 9.4 Flows ناقصة اختبار

### Critical

1. **Native Kotlin logic**:
   - `takeSample` counter reset.
   - `rotateSessionAtMidnightIfNeeded`.
   - `lastKnownSsid` redaction.
   - `splitCurrentSession` empty segment.
   - `recoverStaleCheckpoint`.
   - `SessionCheckpointStore` / `PendingSessionQueue` (مفيش Kotlin unit tests).

2. **Notification cold start / onNewIntent**:
   - `handleOpenIntent`.
   - `consumeUiAction` while Flutter detached.
   - period guard بعد رد متأخر.

3. **START_STICKY / process death**:
   - `resumeFromCheckpoint`.
   - `onDestroy` finalization.

4. **v3 → v4 migration**:
   - الاختبارات الحالية بتغطي v1/v2 → 4، لكن مفيش اختبار صريح لـ v3 → 4.

5. **Undo UI timing**:
   - مدة الـ SnackBar.
   - double-tap.
   - SnackBar replacement.

6. **Unassigned SSID change**:
   - `FakeMonitoringService.setWifi` ما بيعملش split لو `networkId == null`، بينما الـ native بيعمل split على أي identity change.

7. **`_tick` مع service running و session null**:
   - الواجهة ممكن تفضل عارضة session قديمة بعد disconnect.

## 9.5 إزاي تكتب اختبار جديد

### Test 1: Repository

```dart
test('imports a pending session once', () async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final repo = SessionsRepository(db: db);

  final first = await repo.importPendingSession(
    sourceUuid: 'u-1',
    networkId: null,
    startTime: DateTime.now().subtract(const Duration(minutes: 1)),
    endTime: DateTime.now(),
    durationSeconds: 60,
    downloadBytes: 100,
    uploadBytes: 50,
  );
  final second = await repo.importPendingSession(...same uuid...);

  expect(first, isNotNull);
  expect(second, isNull);
  expect((await repo.getAllSessions()).length, 1);
});
```

### Test 2: Controller with fake

```dart
test('disconnect does not create traffic while offline', () async {
  fake.setWifi(connected: true, ssid: 'Dorm');
  await controller.startSession();

  fake.setWifi(connected: false);
  await controller.refresh();

  expect(fake.running, isTrue);
  // حسب السلوك الحالي: مفيش sample أثناء offline
});
```

### Test 3: MethodChannel

```dart
const channel = MethodChannel('com.dormnet/device');

TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
    .setMockMethodCallHandler(channel, (call) async {
  if (call.method == 'getActiveSession') {
    return jsonEncode({
      'uuid': 'u-1',
      'startTimeMs': DateTime.now().millisecondsSinceEpoch,
      'accumulatedDownload': 10,
      'accumulatedUpload': 5,
      'networkId': null,
    });
  }
  return null;
});
```

### Test 4: Widget

```dart
await tester.pumpWidget(
  MaterialApp(
    home: HistoryPage(
      sessionsRepository: repo,
      networksRepository: networksRepo,
    ),
  ),
);
await tester.pumpAndSettle();
expect(find.text('Session History'), findsOneWidget);
```

### تحذير مهم

في Widget tests:

- لازم تعمل stub لـ `com.dormnet/device`، وإلا أي call ليه هيفضل معلّق.
- ما تستخدمش `pumpAndSettle` من غير حدود مع الـ ticker الدائم (1 ثانية). استخدم `pump(Duration(...))` أو أوقف الـ ticker.

## 9.6 ملاحظة عن بيئة الاختبار

لو `flutter test` فشل في تنزيل `sqlite3.x64.windows.dll` من GitHub (DNS/SocketException)، دي مشكلة بيئة/شبكة مش كود. جرّب:

- اتصال إنترنت stable.
- `flutter pub get`.
- تشغيل الاختبارات على جهاز/CI بدل البيئة الحالية.

---

# 10. تمارين للمطوّر

> التمارين مرتبة من الأسهل للأصعب. كل تمرين له hints بس مش حل كامل.

## Exercise 1 — غيّر مدة Undo SnackBar

**المطلوب:** خلي مدة الـ SnackBar 6 ثواني بدل 4، وتأكد إن زرار Undo لسه شغال.

**Hints:**

- ابدأ من `lib/features/history/history_page.dart`.
- دور على `duration: const Duration(seconds: 4)`.
- جرّب reassign session من History.
- فكّر: هل زيادة المدة لوحدها كفاية؟ إيه اللي بيحصل لو المستخدم دوس Undo مرتين؟

## Exercise 2 — أضف خيار `Unassigned` في History Filter

**المطلوب:** خلي المستخدم يقدر يفلتر History على الجلسات غير المصنّفة.

**Hints:**

- `SessionsRepository.getSessionsWithNetworks` عنده parameter `unassignedOnly`.
- `HistoryFilterBar` بتستخدم `int? selectedNetworkId`.
- محتاج قيمة sentinel (مثلاً `-1`) أو flag منفصل.
- خلي بالك من `_fetchSessions` و `_resetFilters`.

## Exercise 3 — اعرض `connectionPeriodId` في تفاصيل الجلسة

**المطلوب:** أضف سطر في `SessionDetailsSheet` يوضح الـ period ID (أو أول 8 حروف منه).

**Hints:**

- `SessionWithNetwork.session.connectionPeriodId`.
- لو `null`، اعرض `"Legacy session"` أو `"—"`.
- اختبر session قديم بدون period.

## Exercise 4 — اكتب Repository Test للتكرار

**المطلوب:** اكتب test يثبت إن `importPendingEntries` بيسترجع نفس الـ UUID في `processedUuids` حتى لو الجلسة موجودة بالفعل.

**Hints:**

- استخدم `NativeDatabase.memory()`.
- اعمل import مرتين بنفس الـ entry.
- راجع `pending_sync_test.dart` و `importPendingEntries`.

## Exercise 5 — حسّن `FakeMonitoringService` للفصل

**المطلوب:** خلي `FakeMonitoringService.setWifi(connected: false)` يطابق الـ native: يقفل الـ segment ويعمل `session = null` بدون إنشاء session جديدة.

**Hints:**

- راجع `TrafficMonitoringService.splitCurrentSession(startNewSession = false)`.
- راجع `FakeMonitoringService.setWifi` و `splitActiveSession`.
- بعد التعديل، شغّل `network_classification_test.dart` وشوف أي اختبارات محتاجة تحديث.

## Exercise 6 — Test لـ Assignment تم إسقاطه

**المطلوب:** اكتب test يتأكد إن `assignNetworkManually` ما بيعتبرش التصنيف ناجحًا لو الـ native رجّع success لكن الـ checkpoint لسه من غير `networkId`.

**Hints:**

- `FakeMonitoringService.dropNextAssignment`.
- `SessionController._assignCurrentSession` بيعيد قراءة `getActiveSession`.
- راجع `activeNetworkId` و `pendingDetection`.

## Exercise 7 — Test لـ Period Grouping

**المطلوب:** اكتب test يثبت إن segmentين لنفس `connectionPeriodId` بيتجمعوا صح، وsegment لاتصال تاني ما بيتخلطش.

**Hints:**

- `Sessions.connectionPeriodId`.
- `importPendingSession` بياخد `connectionPeriodId`.
- اكتب query في `SessionsRepository` أو استخدم `getSessionsWithNetworks`.
- راجع `reassignment_and_usage_analysis_test.dart` أول test.

## Exercise 8 — أضف Debug Diagnostics للـ Dashboard

**المطلوب:** في وضع debug فقط، اعرض:

- `session.uuid`
- `connectionPeriodId`
- `networkId`
- عدد الـ pending sessions

**Hints:**

- `getActiveSession` بيرجع `uuid` و `connectionPeriodId`.
- `getPendingSessions` بيرجع JSON array.
- استخدم `kDebugMode`.
- ما تعرضش ده في release.

## Exercise 9 — Test لـ Midnight Boundary

**المطلوب:** اكتب test (Dart أو Kotlin) يثبت إن `firstLocalMidnightAfter` بترجع 00:00 المحلي بعد `sessionStartMs`.

**Hints:**

- في Kotlin، الدالة private. ممكن تفكر في استخراجها إلى helper صغير قابل للاختبار، أو اختبارها من خلال سلوك الـ service.
- راجع `Calendar.getInstance()` و `set(Calendar.HOUR_OF_DAY, 0)`.
- جرّب وقت 23:59 و 00:01.
- خلي بالك من timezone.

## Exercise 10 — End-to-End Notification Action Test

**المطلوب:** اكتب widget/controller test يحاكي:

1. `consumeUiAction` يرجع `open_add_network` مع `ssid` و `periodId`.
2. Dashboard يفتح `AddNetworkDialog`.
3. لو الـ period اتغير، ما يعملش assign تلقائي.

**Hints:**

- `FakeMonitoringService.nextUiAction`.
- `SessionController._consumeUiAction`.
- `DashboardPage._openAddFromNotification`.
- `notificationPeriodId` و `connectionPeriodId`.
- استخدم `pump` مش `pumpAndSettle` لو الـ ticker شغال.

---

# 11. المرجع النهائي

## 11.1 خريطة الملفات السريعة

```text
lib/
├── main.dart
├── app_shell.dart
├── core/
│   ├── database/app_database.dart
│   ├── services/wifi_traffic_service.dart
│   ├── utils/date_filter.dart
│   ├── utils/formatters.dart
│   └── widgets/usage_bar_chart.dart
├── features/
│   ├── dashboard/
│   │   ├── dashboard_page.dart
│   │   ├── session_controller.dart
│   │   └── widgets/...
│   └── history/
│       ├── history_page.dart
│       └── widgets/...
├── models/traffic_snapshot.dart
└── repositories/
    ├── networks_repository.dart
    ├── sessions_repository.dart
    └── reassignment_repository.dart

android/app/src/main/kotlin/com/dormnet/dormnet_mini/
├── MainActivity.kt
├── DeviceChannelHandler.kt
├── WifiStateReader.kt
├── TrafficMonitoringService.kt
├── SessionCheckpointStore.kt
├── PendingSessionQueue.kt
└── ClassificationNotifier.kt

test/
├── support/fake_monitoring_service.dart
└── ... (test groups)
```

## 11.2 Flow Cheat Sheet

| العملية | Dart | Channel | Kotlin | Storage |
|---|---|---|---|---|
| Start | `SessionController.startSession` | `startMonitoringService` | `startMonitoring` | checkpoint |
| Stop | `SessionController.stopSession` | `stopMonitoringService` | `stopMonitoring` | pending queue |
| Live read | `_tick` | `getActiveSession` | `SessionCheckpointStore.readRaw` | checkpoint |
| Wi-Fi state | `_loadWifi` | `getWifiState` | `WifiStateReader.read` | prefs/live |
| Split | `_assignCurrentSession` | `splitActiveSession` | `splitCurrentSession` | checkpoint |
| Assign | `_assignCurrentSession` | `assignSessionNetwork` | `writeAssignedNetworkId` | prefs |
| Sync | `_syncPending` | `getPendingSessions` | `PendingSessionQueue.readRaw` | prefs |
| Remove synced | `syncPendingSessions` | `removePendingSessions` | `PendingSessionQueue.remove` | prefs |
| Reassign | `ReassignSheet` | — | — | Drift |
| Undo | `history_page.dart` | — | — | Drift |
| Midnight | — | — | `rotateSessionAtMidnightIfNeeded` | checkpoint + queue |

## 11.3 قواعد لازم تحترمها

### Session lifecycle

1. `isRunning` ≠ `sessionActive`.
2. ما تبدأش session وأنت offline.
3. عند disconnect: finalize ثم `resetSessionState`.
4. عند reconnect: `periodId` جديد + session UUID جديد.
5. ما تعملش finalize مرتين لنفس الـ segment.
6. `takeSample()` قبل finalize عشان آخر delta.
7. لو الـ segment مفيهوش ترافيك، ما تسجلوش.

### Native monitoring

8. `SAMPLE_INTERVAL_MS` هو 3 ثواني.
9. استخدم `safeRx`/`safeTx` للتعامل مع `UNSUPPORTED`.
10. delta سالب = counter reset، مش ترافيك سالب.
11. ما توقفش الـ FGS لمجرد تغيير Wi-Fi.
12. `NetworkCallback` لازم يتسجل مرة واحدة.
13. `onLost` لازم يتجاهل شبكة مش هي `currentWifiNetwork`.
14. `lastKnownSsid` لحماية redaction.
15. `onDestroy` لازم يعمل finalize لو `sessionActive`.
16. `START_STICKY` مع `intent == null` → `resumeFromCheckpoint`.

### Classification

17. التصنيف بقرار مستخدم فقط.
18. اسم SSID مش تأكيد.
19. split قبل assign.
20. assignment keyed by UUID.
21. بعد assign، أعد قراءة الـ checkpoint للتأكيد.
22. الإشعار مرة واحدة لكل `periodId`.
23. استخدم `data URI` مختلف لكل PendingIntent.
24. لو الـ period اتغير، ما تعملش assign للـ period الجديد.

### Database

25. `sourceUuid` unique.
26. import idempotent.
27. ما تمسحش pending entry قبل الاستيراد.
28. malformed entries تفضل في الـ queue.
29. network محذوفة → `Unassigned` مش فقدان بيانات.
30. reassignment يغيّر `networkId` فقط.
31. traffic/timestamps immutable.
32. undo يرجّع فقط لو `current == newNetworkId`.
33. multi-session operation = ops واحد + items متعددة.
34. استخدم transactions.
35. أي migration جديدة: bump `schemaVersion` واختبر من كل إصدار.
36. `UNIQUE` column في SQLite يحتاج table recreation.

### Flutter

37. `SessionController` هو المصدر الوحيد لحالة الـ session في Flutter.
38. ما تحسبش ترافيك في Dart.
39. استخدم flags لمنع العمليات المتزامنة.
40. اقفل الـ ticker في `dispose`.
41. `mounted` قبل `setState` وبعد `await`.
42. Widget tests لازم تعمل stub للـ channel.

## 11.4 أوامر مفيدة

```bash
# Flutter
flutter pub get
flutter analyze
flutter test
flutter run

# Kotlin compile
cd android
.\gradlew.bat :app:compileDebugKotlin

# Logs
adb logcat -s DormNetWifi
flutter logs

# SharedPreferences (debuggable)
adb shell run-as com.dormnet.dormnet_mini ls shared_prefs
adb shell run-as com.dormnet.dormnet_mini cat shared_prefs/dormnet_monitoring_prefs.xml

# Database
adb shell run-as com.dormnet.dormnet_mini ls databases

# Service
adb shell dumpsys activity services com.dormnet.dormnet_mini
```

## 11.5 أسئلة تراجع سريعة

لو عايز تتأكد إنك فهمت، جاوب على دول من غير ما تفتح الكود:

1. إيه الفرق بين `isRunning` و `sessionActive`؟
2. إمتى `periodId` يتغير وإمتى يفضل زي ما هو؟
3. ليه `sourceUuid` unique؟
4. ليه بنعمل split قبل `assignSessionNetwork`؟
5. إيه اللي بيحصل لو الـ SSID رجع `null` مؤقتًا؟
6. إيه اللي بيحصل لو الـ process مات والجهاز offline؟
7. ليه `removePendingSessions` بتاخد UUIDs مش بتمسح كل حاجة؟
8. إزاي `firstLocalMidnightAfter` بتشتغل؟
9. ليه `TrafficStats` مش بيقيس كل SSID لوحده؟
10. إيه الفرق بين `SessionCheckpointStore` و `PendingSessionQueue`؟

---

## خاتمة

أهم 3 أفكار في NetScope:

1. **الـ native هو المصدر** — Flutter بيعرض ويعكس، مش بيحسب.
2. **كل segment له هوية** — UUID + periodId + idempotency في كل boundary.
3. **التصنيف قرار مستخدم** — مفيش تخمين، ومفيش إعادة توزيع ترافيك بأثر رجعي.

لو فهمت الثلاثة دول، تقدر تعدّل في المشروع بثقة وتصلّح أي مشكلة في الـ lifecycle أو الـ synchronization.
