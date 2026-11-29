package com.example.versescroll

import android.app.PendingIntent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Quick Settings "Streak" tile (PRD_v14 section 8), Android's stand-in for
 * the iOS Control Center control: shows "4-day streak", opens Profile.
 */
class StreakTileService : TileService() {
    override fun onStartListening() {
        val streak = StreakStore.streak(StreakStore.days(HomeWidgetPlugin.getData(this)))
        qsTile?.apply {
            state = if (streak > 0) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
            if (Build.VERSION.SDK_INT >= 29) subtitle = StreakStore.text(this@StreakTileService, streak)
            contentDescription = StreakStore.text(this@StreakTileService, streak)
            updateTile()
        }
    }

    override fun onClick() {
        val intent = streakIntent(this)
        if (Build.VERSION.SDK_INT >= 34) {
            startActivityAndCollapse(
                PendingIntent.getActivity(
                    this,
                    401,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
