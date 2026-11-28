package com.veto.veto

import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.animation.OvershootInterpolator
import android.widget.TextView

/**
 * Veto's visual language for native surfaces (block screens, widget):
 * warm ink-black paper, bone text, one signal vermilion for "vetoed".
 * Mirrors lib/core/theme/veto_colors.dart.
 */
object VetoStyle {
    val INK = Color.parseColor("#0C0B0A")
    val INK_RAISED = Color.parseColor("#161412")
    val RULE = Color.parseColor("#2B2723")
    val BONE = Color.parseColor("#EEE7DB")
    val BONE_DIM = Color.parseColor("#A39B8F")
    val BONE_FAINT = Color.parseColor("#6B645B")
    val VETO = Color.parseColor("#FF4D2E")

    private val cache = mutableMapOf<String, Typeface>()

    /** Loads a font bundled with the Flutter assets, falling back to a system face. */
    fun font(context: Context, file: String, fallback: Typeface): Typeface =
        cache.getOrPut(file) {
            try {
                Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$file")
            } catch (_: Exception) {
                fallback
            }
        }

    fun display(context: Context) =
        font(context, "BigShouldersDisplay-Black.ttf", Typeface.create("sans-serif-condensed", Typeface.BOLD))

    fun mono(context: Context) =
        font(context, "IBMPlexMono-Medium.ttf", Typeface.MONOSPACE)

    fun body(context: Context) =
        font(context, "IBMPlexSans-Regular.ttf", Typeface.SANS_SERIF)

    fun bodyStrong(context: Context) =
        font(context, "IBMPlexSans-SemiBold.ttf", Typeface.create("sans-serif-medium", Typeface.NORMAL))

    fun dp(context: Context, v: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, context.resources.displayMetrics)

    fun label(context: Context, text: String, color: Int = BONE_DIM, sizeSp: Float = 11f) =
        TextView(context).apply {
            this.text = text.uppercase()
            setTextColor(color)
            textSize = sizeSp
            typeface = mono(context)
            letterSpacing = 0.18f
            gravity = Gravity.CENTER
        }

    fun button(context: Context, text: String, filled: Boolean) = TextView(context).apply {
        this.text = text
        gravity = Gravity.CENTER
        textSize = 16f
        typeface = bodyStrong(context)
        setTextColor(if (filled) INK else BONE)
        background = GradientDrawable().apply {
            cornerRadius = dp(context, 12f)
            if (filled) setColor(BONE) else {
                setColor(Color.TRANSPARENT)
                setStroke(dp(context, 1f).toInt(), RULE)
            }
        }
        isClickable = true
        isFocusable = true
    }

    /** Plays the "stamp slam": drops in large and tilted, lands with a small overshoot. */
    fun slam(view: View, startDelay: Long = 0L) {
        view.alpha = 0f
        view.scaleX = 1.6f
        view.scaleY = 1.6f
        view.rotation = -16f
        AnimatorSet().apply {
            playTogether(
                ObjectAnimator.ofFloat(view, View.ALPHA, 0f, 1f).setDuration(120),
                ObjectAnimator.ofFloat(view, View.SCALE_X, 1.6f, 1f),
                ObjectAnimator.ofFloat(view, View.SCALE_Y, 1.6f, 1f),
                ObjectAnimator.ofFloat(view, View.ROTATION, -16f, -8f),
            )
            duration = 420
            this.startDelay = startDelay
            interpolator = OvershootInterpolator(2.2f)
            start()
        }
    }
}

/**
 * A rubber-stamp seal: double ring with the word in the middle.
 * Drawn rather than an image so it stays crisp at any density.
 */
class StampView(context: Context, private val word: String, private val color: Int = VetoStyle.VETO) :
    View(context) {

    private val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        this.color = this@StampView.color
    }
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        this.color = this@StampView.color
        typeface = VetoStyle.display(context)
        textAlign = Paint.Align.CENTER
        letterSpacing = 0.04f
    }
    private val oval = RectF()

    override fun onDraw(canvas: Canvas) {
        val s = minOf(width, height).toFloat()
        val cx = width / 2f
        val cy = height / 2f
        ring.strokeWidth = s * 0.035f
        oval.set(cx - s * 0.46f, cy - s * 0.46f, cx + s * 0.46f, cy + s * 0.46f)
        canvas.drawOval(oval, ring)
        ring.strokeWidth = s * 0.012f
        oval.inset(s * 0.06f, s * 0.06f)
        canvas.drawOval(oval, ring)
        // Bar across the middle, like a struck-through ballot line
        text.textSize = s * 0.26f
        val textWidth = text.measureText(word)
        val baseline = cy - (text.descent() + text.ascent()) / 2f
        canvas.drawText(word, cx, baseline, text)
        ring.strokeWidth = s * 0.02f
        val barY1 = cy - s * 0.2f
        val barY2 = cy + s * 0.2f
        canvas.drawLine(cx - textWidth / 2f, barY1, cx + textWidth / 2f, barY1, ring)
        canvas.drawLine(cx - textWidth / 2f, barY2, cx + textWidth / 2f, barY2, ring)
    }
}
