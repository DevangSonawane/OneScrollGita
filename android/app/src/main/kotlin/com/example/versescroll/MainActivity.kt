package com.example.versescroll

import android.os.Bundle
import androidx.core.view.WindowCompat
import com.ryanheise.audioservice.AudioServiceActivity

// AudioServiceActivity keeps Shravan playing in the background (PRD_v4).
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Draw behind the system bars on every Android version, as Android 15+
        // already does for apps targeting SDK 35 (Play Console recommendation,
        // 2026-11-28). Flutter screens pad themselves with SafeArea/MediaQuery.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }
}
