package fyi.procrastinator.phoebe.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import fyi.procrastinator.phoebe.MainActivity
import fyi.procrastinator.phoebe.R
import org.json.JSONObject

/**
 * Home screen widgets (plan §8.10). They only draw what Dart prepared
 * (lib/data/home_widgets/widget_data.dart): spending, never income or
 * balances.
 */
abstract class PhoebeWidget : HomeWidgetProvider() {
    abstract fun draw(context: Context, d: JSONObject): RemoteViews

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, widgetData: SharedPreferences) {
        val data = try {
            JSONObject(widgetData.getString("data", null) ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        for (id in ids) manager.updateAppWidget(id, draw(context, data))
    }

    protected fun views(context: Context, layout: Int) = RemoteViews(context.packageName, layout)

    protected fun RemoteViews.opens(context: Context, view: Int, what: String) =
        setOnClickPendingIntent(
            view,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("phoebe://$what")),
        )

    protected fun dp(context: Context, v: Float) = v * context.resources.displayMetrics.density
}

/** The month's total and the last three payments. */
class SpentWidget : PhoebeWidget() {
    override fun draw(context: Context, d: JSONObject) = views(context, R.layout.widget_spent).apply {
        setTextViewText(R.id.title, if (d.has("month")) "Spent in " + d.optString("month") else "Spent this month")
        setTextViewText(R.id.amount, d.optString("spent", "₹–"))
        val rows = listOf(
            Triple(R.id.row1, R.id.name1, R.id.amount1),
            Triple(R.id.row2, R.id.name2, R.id.amount2),
            Triple(R.id.row3, R.id.name3, R.id.amount3),
        )
        val dots = listOf(R.id.dot1, R.id.dot2, R.id.dot3)
        val recent = d.optJSONArray("recent")
        rows.forEachIndexed { i, (row, name, amount) ->
            val r = recent?.optJSONObject(i)
            setViewVisibility(row, if (r == null) View.GONE else View.VISIBLE)
            if (r != null) {
                setTextViewText(name, r.optString("name"))
                setTextViewText(amount, r.optString("amount"))
                setInt(dots[i], "setColorFilter", r.optInt("colour"))
            }
        }
        opens(context, R.id.root, "home")
    }
}

/** Monday to Sunday as bars, today in lime, and the add key. */
class WeekWidget : PhoebeWidget() {
    override fun draw(context: Context, d: JSONObject) = views(context, R.layout.widget_week).apply {
        setTextViewText(R.id.amount, d.optString("week", "₹–"))
        setImageViewBitmap(R.id.bars, bars(context, d))
        opens(context, R.id.root, "home")
        opens(context, R.id.add, "add")
    }

    private fun bars(context: Context, d: JSONObject): Bitmap {
        val w = dp(context, 280f).toInt()
        val h = dp(context, 64f).toInt()
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val days = d.optJSONArray("days")
        val values = LongArray(7) { maxOf(0L, days?.optLong(it) ?: 0L) }
        val top = maxOf(1L, values.max())
        val today = d.optInt("today", -1)
        val label = dp(context, 16f)
        val slot = w / 7f
        val bar = dp(context, 14f)
        val least = dp(context, 5f)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = dp(context, 10.5f)
            textAlign = Paint.Align.CENTER
        }
        for (i in 0..6) {
            val x = slot * i + slot / 2
            val height = least + (h - label - least) * (values[i].toFloat() / top)
            paint.color = context.getColor(if (i == today) R.color.phoebe_accent else R.color.phoebe_raised)
            canvas.drawRoundRect(RectF(x - bar / 2, h - label - height, x + bar / 2, h - label), bar / 3, bar / 3, paint)
            text.color = context.getColor(if (i == today) R.color.phoebe_text else R.color.phoebe_text3)
            canvas.drawText("MTWTFSS".substring(i, i + 1), x, h - dp(context, 3f), text)
        }
        return bitmap
    }
}

/** The month's budget as a ring, with what is left inside. */
class BudgetWidget : PhoebeWidget() {
    override fun draw(context: Context, d: JSONObject) = views(context, R.layout.widget_budget).apply {
        val b = d.optJSONObject("budget")
        val over = b?.optBoolean("over") ?: false
        setTextViewText(R.id.amount, b?.optString("left") ?: "Set a budget")
        setTextViewText(R.id.caption, if (b == null) "in Insights" else if (over) "over budget" else "left this month")
        setTextColor(R.id.amount, context.getColor(if (over) R.color.phoebe_caution else R.color.phoebe_text))
        setImageViewBitmap(R.id.ring, ring(context, b?.optDouble("used") ?: 0.0, over))
        opens(context, R.id.root, "insights")
    }

    private fun ring(context: Context, used: Double, over: Boolean): Bitmap {
        val size = dp(context, 132f)
        val stroke = dp(context, 11f)
        val bitmap = Bitmap.createBitmap(size.toInt(), size.toInt(), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val box = RectF(stroke / 2, stroke / 2, size - stroke / 2, size - stroke / 2)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
            color = context.getColor(R.color.phoebe_raised)
        }
        canvas.drawArc(box, 0f, 360f, false, paint)
        if (used > 0) {
            paint.color = context.getColor(if (over) R.color.phoebe_caution else R.color.phoebe_accent)
            canvas.drawArc(box, -90f, (360 * used).toFloat(), false, paint)
        }
        return bitmap
    }
}

/** Add an expense, or go through what waits for a category. */
class QuickAddWidget : PhoebeWidget() {
    override fun draw(context: Context, d: JSONObject) = views(context, R.layout.widget_quick_add).apply {
        val n = d.optInt("review")
        setTextViewText(R.id.review, "$n to review")
        setViewVisibility(R.id.review, if (n == 0) View.GONE else View.VISIBLE)
        opens(context, R.id.add, "add")
        opens(context, R.id.review, "review")
    }
}
