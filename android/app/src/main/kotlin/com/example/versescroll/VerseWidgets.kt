package com.example.versescroll

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate

/** Opens the app, at [verseId] when given (handled by the app's /verse route). */
private fun openApp(context: Context, verseId: String?, requestCode: Int): PendingIntent {
    val intent = if (verseId == null) {
        Intent(context, MainActivity::class.java)
    } else {
        Intent(
            Intent.ACTION_VIEW,
            Uri.parse("gitaapp://open/verse?id=" + Uri.encode(verseId)),
            context,
            MainActivity::class.java,
        )
    }.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
    return PendingIntent.getActivity(
        context,
        requestCode,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}

private fun readArray(data: SharedPreferences, key: String): JSONArray =
    try {
        JSONArray(data.getString(key, "[]") ?: "[]")
    } catch (e: Exception) {
        JSONArray()
    }

/** Verse of the day. The app stores the next 30 days; this picks today's. */
class DailyVerseWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val days = readArray(widgetData, "daily_verses")
        val today = LocalDate.now().toString()
        var verse: JSONObject? = null
        for (i in 0 until days.length()) {
            val d = days.getJSONObject(i)
            if (d.optString("date") <= today) verse = d // latest day not in the future
        }
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_daily)
            if (verse == null) {
                views.setTextViewText(R.id.daily_text, context.getString(R.string.widget_open_app))
                views.setTextViewText(R.id.daily_ref, context.getString(R.string.app_name_widget))
                views.setOnClickPendingIntent(R.id.daily_root, openApp(context, null, 100))
            } else {
                views.setTextViewText(R.id.daily_text, verse.optString("text"))
                views.setTextViewText(R.id.daily_ref, "Bhagavad-gītā " + verse.optString("label"))
                views.setOnClickPendingIntent(
                    R.id.daily_root,
                    openApp(context, verse.optString("id"), 100),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/** Continue reading: the last verse read, plus a few before it. */
class RecentWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val items = readArray(widgetData, "history_items")
        val chips = intArrayOf(R.id.recent_1, R.id.recent_2, R.id.recent_3)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_recent)
            if (items.length() == 0) {
                views.setViewVisibility(R.id.recent_main, View.GONE)
                views.setViewVisibility(R.id.recent_more, View.GONE)
                views.setViewVisibility(R.id.recent_empty, View.VISIBLE)
                views.setOnClickPendingIntent(R.id.recent_root, openApp(context, null, 200))
            } else {
                val first = items.getJSONObject(0)
                views.setViewVisibility(R.id.recent_main, View.VISIBLE)
                views.setViewVisibility(R.id.recent_empty, View.GONE)
                views.setTextViewText(R.id.recent_ref, "Bhagavad-gītā " + first.optString("label"))
                views.setTextViewText(R.id.recent_text, first.optString("text"))
                views.setOnClickPendingIntent(
                    R.id.recent_main,
                    openApp(context, first.optString("id"), 200),
                )
                views.setOnClickPendingIntent(R.id.recent_root, openApp(context, first.optString("id"), 201))
                views.setViewVisibility(R.id.recent_more, if (items.length() > 1) View.VISIBLE else View.GONE)
                for (i in chips.indices) {
                    val item = items.optJSONObject(i + 1)
                    if (item == null) {
                        views.setViewVisibility(chips[i], View.GONE)
                    } else {
                        views.setViewVisibility(chips[i], View.VISIBLE)
                        views.setTextViewText(chips[i], item.optString("label"))
                        views.setOnClickPendingIntent(
                            chips[i],
                            openApp(context, item.optString("id"), 210 + i),
                        )
                    }
                }
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/** The Start Listening link (PRD_v11): the app plays only with Shravan. */
internal fun listenIntent(context: Context): Intent =
    Intent(
        Intent.ACTION_VIEW,
        Uri.parse("gitaapp://open/quick?type=com.onescrollgita.app.quick.start-listening"),
        context,
        MainActivity::class.java,
    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)

private val devanagariDigits = charArrayOf('०', '१', '२', '३', '४', '५', '६', '७', '८', '९')

/**
 * Listen (PRD_v11): the last place listened to, from the app's
 * "listen_state" (chapter, title in the reading language, verse label).
 * Tapping opens the app through the Start Listening link. No purchase data.
 */
class ListenWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val state = try {
            JSONObject(widgetData.getString("listen_state", "{}") ?: "{}")
        } catch (e: Exception) {
            JSONObject()
        }
        val chapter = state.optInt("chapter", 1).coerceIn(1, 18)
        val hindi = state.optString("lang") == "hi"
        val number = if (hindi) {
            "अध्याय " + chapter.toString().map { devanagariDigits[it - '0'] }.joinToString("")
        } else {
            "Chapter $chapter"
        }
        val label = state.optString("label")
        val place = if (label.isEmpty()) number else "$number · $label"
        val title = state.optString("title").ifEmpty {
            "Observing the Armies on the Battlefield of Kurukṣetra"
        }
        val cover = context.resources.getIdentifier(
            "listen_cover_%02d".format(chapter),
            "drawable",
            context.packageName,
        )
        val tap = PendingIntent.getActivity(
            context,
            300,
            listenIntent(context),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_listen)
            views.setTextViewText(R.id.listen_title, title)
            views.setTextViewText(R.id.listen_place, place)
            if (cover != 0) views.setImageViewResource(R.id.listen_cover, cover)
            views.setOnClickPendingIntent(R.id.listen_root, tap)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/**
 * Streak (PRD_v14 section 8). The app stores the days read (`streak_days`,
 * local yyyy-MM-dd, newest first); the widget counts the streak itself with
 * the app's rule (lib/domain/streak.dart: today, or else yesterday, then each
 * day before), so it stays right after midnight without the app. Calm wording,
 * as in PRD_v2: no countdown, no warnings.
 */
internal object StreakStore {
    fun days(data: SharedPreferences): Set<String> {
        val list = readArray(data, "streak_days")
        return (0 until list.length()).map { list.optString(it) }.toSet()
    }

    fun streak(read: Set<String>, today: LocalDate = LocalDate.now()): Int {
        var cursor = today
        if (!read.contains(cursor.toString())) cursor = cursor.minusDays(1)
        var n = 0
        while (read.contains(cursor.toString())) {
            n += 1
            cursor = cursor.minusDays(1)
        }
        return n
    }

    /** The last 7 days, oldest first, ending today. */
    fun week(read: Set<String>, today: LocalDate = LocalDate.now()): List<Boolean> =
        (6 downTo 0).map { read.contains(today.minusDays(it.toLong()).toString()) }

    fun text(context: Context, n: Int): String = when (n) {
        0 -> context.getString(R.string.widget_streak_begin)
        1 -> "Streak started"
        else -> "$n-day streak"
    }
}

internal fun streakIntent(context: Context): Intent =
    Intent(
        Intent.ACTION_VIEW,
        Uri.parse("gitaapp://open/profile"),
        context,
        MainActivity::class.java,
    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)

class StreakWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val read = StreakStore.days(widgetData)
        val streak = StreakStore.streak(read)
        val week = StreakStore.week(read)
        val dots = intArrayOf(
            R.id.streak_dot_1, R.id.streak_dot_2, R.id.streak_dot_3, R.id.streak_dot_4,
            R.id.streak_dot_5, R.id.streak_dot_6, R.id.streak_dot_7,
        )
        val tap = PendingIntent.getActivity(
            context,
            400,
            streakIntent(context),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_streak)
            if (streak > 0) {
                views.setViewVisibility(R.id.streak_count, View.VISIBLE)
                views.setTextViewText(R.id.streak_count, streak.toString())
                views.setTextViewText(R.id.streak_caption, context.getString(R.string.widget_streak_days))
            } else {
                views.setViewVisibility(R.id.streak_count, View.GONE)
                views.setTextViewText(R.id.streak_caption, context.getString(R.string.widget_streak_begin))
            }
            for (i in dots.indices) {
                views.setImageViewResource(
                    dots[i],
                    if (week[i]) R.drawable.widget_dot_on else R.drawable.widget_dot_off,
                )
            }
            views.setContentDescription(
                R.id.streak_root,
                StreakStore.text(context, streak) + ". Read on " + week.count { it } +
                    " of the last 7 days",
            )
            views.setOnClickPendingIntent(R.id.streak_root, tap)
            appWidgetManager.updateAppWidget(id, views)
        }
        // The Quick Settings tile shows the same count.
        try {
            android.service.quicksettings.TileService.requestListeningState(
                context,
                android.content.ComponentName(context, StreakTileService::class.java),
            )
        } catch (e: Exception) {
            // The tile is not added; nothing to refresh.
        }
    }
}
