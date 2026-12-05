package ru.crown.russia2

import android.app.Activity
import android.os.Bundle
import android.graphics.*
import android.view.*
import android.widget.FrameLayout
import android.widget.TextView
import kotlin.math.*

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_FULLSCREEN
            or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            or View.SYSTEM_UI_FLAG_LAYOUT_STABLE)
        val root = FrameLayout(this)
        val world = WorldView(this)
        root.addView(world)
        val title = TextView(this).apply {
            text = "CROWN RUSSIA 2   •   MOBILE TEST 0.1"
            setTextColor(Color.WHITE); textSize = 13f
            setShadowLayer(5f, 1f, 1f, Color.BLACK)
            setPadding(22, 16, 10, 10)
        }
        root.addView(title)
        val controls = TextView(this).apply {
            text = "◀      ▲      ▶                                      │      ГАЗ      ТОРМОЗ"
            setTextColor(Color.WHITE); textSize = 18f; gravity = Gravity.CENTER
            setBackgroundColor(0x55303030)
        }
        val lp = FrameLayout.LayoutParams(-1, 76, Gravity.BOTTOM)
        root.addView(controls, lp)
        controls.setOnTouchListener { _, e ->
            world.control = when {
                e.x < controls.width * .42f -> (e.x / (controls.width * .42f) * 2 - 1).coerceIn(-1f,1f)
                else -> 0f
            }
            true
        }
        setContentView(root)
    }
}

private class WorldView : View {
    var control = 0f
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private var t = 0f
    constructor(c: android.content.Context) : super(c)
    override fun onDraw(c: Canvas) {
        val w = width.toFloat(); val h = height.toFloat()
        c.drawColor(Color.rgb(118, 177, 210))
        p.color = Color.rgb(238, 174, 105)
        c.drawCircle(w*.78f, h*.18f, h*.075f, p)
        p.color = Color.rgb(83, 133, 111)
        c.drawRect(0f,h*.48f,w,h*.64f,p)
        // skyline
        for (i in 0..11) {
            val x = i*w/10f
            val bh = h*(.12f + ((i*37)%9)*.018f)
            p.color = Color.rgb(91+i%3*8, 103+i%4*6, 112+i%3*7)
            c.drawRect(x,h*.48f-bh,x+w*.075f,h*.48f,p)
            p.color = Color.rgb(225, 190, 120)
            for (r in 0..2) for (k in 0..1)
                c.drawRect(x+8+k*14,h*.48f-bh+10+r*15,x+16+k*14,h*.48f-bh+18+r*15,p)
        }
        // road perspective
        val road = Path().apply {
            moveTo(w*.43f,h*.48f); lineTo(w*.57f,h*.48f)
            lineTo(w*.92f,h); lineTo(w*.08f,h); close()
        }
        p.color = Color.rgb(48,50,54); c.drawPath(road,p)
        p.color = Color.rgb(230,220,180); p.strokeWidth = 5f
        c.drawLine(w*.5f,h*.53f,w*.5f,h,p)
        // sidewalks
        p.color = Color.rgb(125,125,120)
        c.drawLine(w*.43f,h*.49f,w*.08f,h, p); c.drawLine(w*.57f,h*.49f,w*.92f,h,p)
        // player placeholder
        val px = w*.5f + control*w*.16f
        p.color = Color.rgb(25,27,32); c.drawOval(px-17,h*.72f,px+17,h*.83f,p)
        p.color = Color.rgb(220,185,150); c.drawCircle(px,h*.69f,12f,p)
        p.color = Color.rgb(170,30,35); c.drawRect(px-12,h*.70f,px+12,h*.78f,p)
        p.color = Color.WHITE; p.textSize=16f
        c.drawText("Тестовая улица • управление в разработке", 22f,h-95f,p)
    }
}
