package com.example.traceur_app

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.os.Bundle
import android.os.CancellationSignal
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.text.Layout
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.util.Log
import java.io.FileOutputStream

internal data class DonneesContratVente(
    val title: String,
    val subtitle: String,
    val sellerHeading: String,
    val sellerLabel: String,
    val seller: String,
    val buyerHeading: String,
    val buyerLabel: String,
    val buyer: String,
    val animalsHeading: String,
    val animals: List<String>,
    val saleDetailsHeading: String,
    val priceLabel: String,
    val price: String,
    val dateLabel: String,
    val date: String,
    val timeLabel: String,
    val time: String,
    val placeLabel: String,
    val place: String,
    val statement: String,
    val sellerSignature: String,
    val buyerSignature: String,
    val rightToLeft: Boolean,
)

internal class ContratVentePrintAdapter(
    private val document: DonneesContratVente,
) : PrintDocumentAdapter() {
    private data class SectionRange(
        val start: Int,
        val end: Int,
        val isStatement: Boolean,
    )

    private data class ContratLayout(
        val text: StaticLayout,
        val sections: List<SectionRange>,
    )

    private var pdfDocument: PdfDocument? = null
    private var pageCount = 1
    private var contractLayout: ContratLayout? = null

    override fun onLayout(
        oldAttributes: PrintAttributes?,
        newAttributes: PrintAttributes,
        cancellationSignal: CancellationSignal,
        callback: LayoutResultCallback,
        extras: Bundle?,
    ) {
        if (cancellationSignal.isCanceled) {
            callback.onLayoutCancelled()
            return
        }

        contractLayout = createContractLayout()
        pageCount = calculatePageCount(contractLayout!!.text.height)
        callback.onLayoutFinished(
            PrintDocumentInfo.Builder("${document.title}.pdf")
                .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                .setPageCount(pageCount)
                .build(),
            true,
        )
    }

    override fun onWrite(
        pages: Array<out PageRange>,
        destination: android.os.ParcelFileDescriptor,
        cancellationSignal: CancellationSignal,
        callback: WriteResultCallback,
    ) {
        val output = PdfDocument()
        pdfDocument = output
        try {
            val layout = contractLayout ?: createContractLayout()
            pageCount = calculatePageCount(layout.text.height)
            for (pageIndex in 0 until pageCount) {
                if (cancellationSignal.isCanceled) {
                    callback.onWriteCancelled()
                    return
                }

                val pageInfo = PdfDocument.PageInfo.Builder(
                    PAGE_WIDTH,
                    PAGE_HEIGHT,
                    pageIndex + 1,
                ).create()
                val page = output.startPage(pageInfo)
                drawPage(page.canvas, pageIndex, layout)
                output.finishPage(page)
            }
            FileOutputStream(destination.fileDescriptor).use(output::writeTo)
            callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
        } catch (error: Exception) {
            Log.e(TAG, "Impossible de générer le contrat PDF.", error)
            callback.onWriteFailed(error.localizedMessage)
        } finally {
            output.close()
            pdfDocument = null
        }
    }

    private fun createContractLayout(): ContratLayout {
        val builder = SpannableStringBuilder()
        val sections = mutableListOf<SectionRange>()

        fun appendHeading(text: String) {
            val start = builder.length
            builder.append(text).append('\n')
            builder.setSpan(
                ForegroundColorSpan(COLOR_GREEN),
                start,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
            builder.setSpan(
                StyleSpan(Typeface.BOLD),
                start,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
        }

        fun appendLabelValue(label: String, value: String) {
            val labelStart = builder.length
            builder.append(label).append(": ")
            builder.setSpan(
                ForegroundColorSpan(COLOR_MUTED),
                labelStart,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
            builder.setSpan(
                StyleSpan(Typeface.BOLD),
                labelStart,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )

            val valueStart = builder.length
            builder.append(value).append('\n')
            builder.setSpan(
                ForegroundColorSpan(COLOR_INK),
                valueStart,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
            builder.setSpan(
                StyleSpan(Typeface.BOLD),
                valueStart,
                builder.length,
                Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
            )
        }

        val animalStart = builder.length
        appendHeading(document.animalsHeading)
        document.animals.forEach { animal ->
            builder.append("• ").append(animal).append('\n')
        }
        sections += SectionRange(animalStart, builder.length, false)

        builder.append('\n')
        val detailsStart = builder.length
        appendHeading(document.saleDetailsHeading)
        appendLabelValue(document.priceLabel, document.price)
        appendLabelValue(document.dateLabel, document.date)
        appendLabelValue(document.timeLabel, document.time)
        appendLabelValue(document.placeLabel, document.place)
        sections += SectionRange(detailsStart, builder.length, false)

        builder.append('\n')
        val statementStart = builder.length
        builder.append(document.statement).append('\n')
        builder.setSpan(
            ForegroundColorSpan(COLOR_DARK_GREEN),
            statementStart,
            builder.length,
            Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
        )
        builder.setSpan(
            StyleSpan(Typeface.BOLD),
            statementStart,
            builder.length,
            Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
        )
        sections += SectionRange(statementStart, builder.length, true)

        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_INK
            textSize = BODY_TEXT_SIZE
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        val textLayout = StaticLayout.Builder.obtain(
            builder,
            0,
            builder.length,
            paint,
            BODY_LAYOUT_WIDTH,
        )
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setTextDirection(
                if (document.rightToLeft) TextDirectionHeuristics.RTL
                else TextDirectionHeuristics.LTR,
            )
            .setLineSpacing(4f, 1f)
            .setIncludePad(false)
            .build()
        return ContratLayout(textLayout, sections)
    }

    private fun calculatePageCount(bodyHeight: Int): Int {
        if (bodyHeight + SIGNATURE_HEIGHT <= FIRST_BODY_CAPACITY) return 1

        var remainingHeight = (bodyHeight - FIRST_BODY_CAPACITY).coerceAtLeast(0)
        var continuationPages = 1
        val continuationBodyCapacity = CONTINUATION_BODY_CAPACITY - SIGNATURE_HEIGHT
        while (remainingHeight > continuationBodyCapacity) {
            remainingHeight -= continuationBodyCapacity
            continuationPages++
        }
        return continuationPages + 1
    }

    private fun drawPage(
        canvas: Canvas,
        pageIndex: Int,
        layout: ContratLayout,
    ) {
        canvas.drawColor(COLOR_WHITE)
        drawTopAccent(canvas)
        if (pageIndex == 0) {
            drawDocumentHeader(canvas)
            drawPartiesCard(canvas)
        } else {
            drawContinuationHeader(canvas)
        }

        val bodyOffset = bodyOffsetForPage(pageIndex)
        val bodyStart = if (pageIndex == 0) FIRST_BODY_TOP else CONTINUATION_BODY_TOP
        val bodyCapacity = if (pageIndex == 0) {
            FIRST_BODY_CAPACITY
        } else {
            CONTINUATION_BODY_CAPACITY - SIGNATURE_HEIGHT
        }
        val visibleHeight = (layout.text.height - bodyOffset)
            .coerceIn(0, bodyCapacity)
        drawSectionBackgrounds(canvas, layout, bodyOffset, visibleHeight, bodyStart)
        drawBody(canvas, layout.text, bodyOffset, visibleHeight, bodyStart)

        if (pageIndex == pageCount - 1) {
            val signatureOffset = (layout.text.height - bodyOffset).coerceAtLeast(0)
            val signatureTop = bodyStart + signatureOffset + SIGNATURE_GAP
            drawSignatures(canvas, signatureTop)
        }
        drawFooter(canvas, pageIndex)
    }

    private fun drawTopAccent(canvas: Canvas) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = COLOR_GREEN }
        canvas.drawRoundRect(
            RectF(MARGIN, 30f, PAGE_WIDTH - MARGIN, 37f),
            3f,
            3f,
            paint,
        )
    }

    private fun drawDocumentHeader(canvas: Canvas) {
        val titleHeight = drawWrappedText(
            canvas = canvas,
            text = document.title,
            left = MARGIN + 4f,
            top = 56f,
            width = CONTENT_WIDTH - 8,
            textSize = 23f,
            color = COLOR_DARK_GREEN,
            bold = true,
        )
        drawWrappedText(
            canvas = canvas,
            text = document.subtitle,
            left = MARGIN + 4f,
            top = 60f + titleHeight,
            width = CONTENT_WIDTH - 8,
            textSize = 12f,
            color = COLOR_MUTED,
            bold = false,
        )
    }

    private fun drawContinuationHeader(canvas: Canvas) {
        drawWrappedText(
            canvas = canvas,
            text = document.title,
            left = MARGIN + 4f,
            top = 43f,
            width = CONTENT_WIDTH - 8,
            textSize = 13f,
            color = COLOR_DARK_GREEN,
            bold = true,
        )
    }

    private fun drawPartiesCard(canvas: Canvas) {
        val card = RectF(
            MARGIN,
            PARTIES_TOP,
            PAGE_WIDTH - MARGIN,
            PARTIES_TOP + PARTIES_HEIGHT,
        )
        drawCard(canvas, card)
        val divider = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_BORDER
            strokeWidth = 1f
        }
        canvas.drawLine(
            PAGE_WIDTH / 2f,
            PARTIES_TOP + 17f,
            PAGE_WIDTH / 2f,
            PARTIES_TOP + PARTIES_HEIGHT - 17f,
            divider,
        )

        val columnWidth = (CONTENT_WIDTH - 44) / 2
        val leftX = MARGIN + 14f
        val rightX = PAGE_WIDTH / 2f + 8f
        if (document.rightToLeft) {
            drawPartyColumn(
                canvas,
                rightX,
                columnWidth,
                document.sellerHeading,
                document.sellerLabel,
                document.seller,
            )
            drawPartyColumn(
                canvas,
                leftX,
                columnWidth,
                document.buyerHeading,
                document.buyerLabel,
                document.buyer,
            )
        } else {
            drawPartyColumn(
                canvas,
                leftX,
                columnWidth,
                document.sellerHeading,
                document.sellerLabel,
                document.seller,
            )
            drawPartyColumn(
                canvas,
                rightX,
                columnWidth,
                document.buyerHeading,
                document.buyerLabel,
                document.buyer,
            )
        }
    }

    private fun drawPartyColumn(
        canvas: Canvas,
        left: Float,
        width: Int,
        heading: String,
        label: String,
        value: String,
    ) {
        drawWrappedText(
            canvas,
            heading,
            left,
            PARTIES_TOP + 15f,
            width,
            12f,
            COLOR_GREEN,
            true,
        )
        drawWrappedText(
            canvas,
            label,
            left,
            PARTIES_TOP + 46f,
            width,
            10f,
            COLOR_MUTED,
            false,
        )
        drawWrappedText(
            canvas,
            value,
            left,
            PARTIES_TOP + 64f,
            width,
            14f,
            COLOR_INK,
            true,
        )
    }

    private fun drawSectionBackgrounds(
        canvas: Canvas,
        layout: ContratLayout,
        bodyOffset: Int,
        visibleHeight: Int,
        bodyStart: Int,
    ) {
        if (visibleHeight <= 0) return
        val visibleTop = bodyOffset.toFloat()
        val visibleBottom = (bodyOffset + visibleHeight).toFloat()
        layout.sections.forEach { section ->
            val startLine = layout.text.getLineForOffset(section.start)
            val endLine = layout.text.getLineForOffset((section.end - 1).coerceAtLeast(section.start))
            val sectionTop = layout.text.getLineTop(startLine).toFloat() - 7f
            val sectionBottom = layout.text.getLineBottom(endLine).toFloat() + 7f
            val clippedTop = maxOf(sectionTop, visibleTop)
            val clippedBottom = minOf(sectionBottom, visibleBottom)
            if (clippedTop >= clippedBottom) return@forEach

            val rect = RectF(
                MARGIN,
                bodyStart + clippedTop - bodyOffset,
                PAGE_WIDTH - MARGIN,
                bodyStart + clippedBottom - bodyOffset,
            )
            if (section.isStatement) {
                val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = COLOR_PALE_GREEN }
                canvas.drawRoundRect(rect, 12f, 12f, fill)
            } else {
                drawCard(canvas, rect)
            }
        }
    }

    private fun drawBody(
        canvas: Canvas,
        layout: StaticLayout,
        bodyOffset: Int,
        visibleHeight: Int,
        bodyStart: Int,
    ) {
        if (visibleHeight <= 0) return
        canvas.save()
        canvas.translate(MARGIN + BODY_HORIZONTAL_PADDING, bodyStart - bodyOffset.toFloat())
        canvas.clipRect(
            0f,
            bodyOffset.toFloat(),
            BODY_LAYOUT_WIDTH.toFloat(),
            (bodyOffset + visibleHeight).toFloat(),
        )
        layout.draw(canvas)
        canvas.restore()
    }

    private fun drawSignatures(canvas: Canvas, top: Int) {
        val leftX = MARGIN + 12f
        val rightX = PAGE_WIDTH / 2f + 8f
        val columnWidth = (CONTENT_WIDTH - 40) / 2
        val leftLabel = if (document.rightToLeft) {
            document.buyerSignature
        } else {
            document.sellerSignature
        }
        val rightLabel = if (document.rightToLeft) {
            document.sellerSignature
        } else {
            document.buyerSignature
        }
        drawSignature(canvas, leftX, top, columnWidth, leftLabel)
        drawSignature(canvas, rightX, top, columnWidth, rightLabel)
    }

    private fun drawSignature(
        canvas: Canvas,
        left: Float,
        top: Int,
        width: Int,
        label: String,
    ) {
        drawWrappedText(
            canvas,
            label,
            left,
            top.toFloat(),
            width,
            12f,
            COLOR_DARK_GREEN,
            true,
        )
        val linePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_BORDER
            strokeWidth = 1.2f
        }
        canvas.drawLine(
            left,
            top + 44f,
            left + width,
            top + 44f,
            linePaint,
        )
    }

    private fun drawFooter(canvas: Canvas, pageIndex: Int) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_MUTED
            textSize = 9f
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        canvas.drawText(
            "${pageIndex + 1} / $pageCount",
            PAGE_WIDTH / 2f,
            PAGE_HEIGHT - 18f,
            paint,
        )
    }

    private fun drawCard(canvas: Canvas, rect: RectF) {
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_WHITE
            style = Paint.Style.FILL
        }
        canvas.drawRoundRect(rect, 12f, 12f, fill)
        val border = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = COLOR_BORDER
            style = Paint.Style.STROKE
            strokeWidth = 1f
        }
        canvas.drawRoundRect(rect, 12f, 12f, border)
    }

    private fun drawWrappedText(
        canvas: Canvas,
        text: String,
        left: Float,
        top: Float,
        width: Int,
        textSize: Float,
        color: Int,
        bold: Boolean,
    ): Int {
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            this.color = color
            this.textSize = textSize
            typeface = Typeface.create(
                "sans-serif",
                if (bold) Typeface.BOLD else Typeface.NORMAL,
            )
        }
        val textLayout = StaticLayout.Builder.obtain(
            text,
            0,
            text.length,
            paint,
            width,
        )
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .setTextDirection(
                if (document.rightToLeft) TextDirectionHeuristics.RTL
                else TextDirectionHeuristics.LTR,
            )
            .setIncludePad(false)
            .setMaxLines(3)
            .build()
        canvas.save()
        canvas.translate(left, top)
        textLayout.draw(canvas)
        canvas.restore()
        return textLayout.height
    }

    private fun bodyOffsetForPage(pageIndex: Int): Int {
        if (pageIndex == 0) return 0
        val continuationBodyCapacity = CONTINUATION_BODY_CAPACITY - SIGNATURE_HEIGHT
        return FIRST_BODY_CAPACITY + (pageIndex - 1) * continuationBodyCapacity
    }

    companion object {
        private const val TAG = "TraceurContractPdf"
        private const val PAGE_WIDTH = 595
        private const val PAGE_HEIGHT = 842
        private const val MARGIN = 40f
        private const val CONTENT_WIDTH = 515
        private const val PARTIES_TOP = 154f
        private const val PARTIES_HEIGHT = 139f
        private const val FIRST_BODY_TOP = 315
        private const val CONTINUATION_BODY_TOP = 78
        private const val BODY_BOTTOM = 770
        private const val FIRST_BODY_CAPACITY = BODY_BOTTOM - FIRST_BODY_TOP
        private const val CONTINUATION_BODY_CAPACITY = BODY_BOTTOM - CONTINUATION_BODY_TOP
        private const val SIGNATURE_HEIGHT = 112
        private const val SIGNATURE_GAP = 16
        private const val BODY_HORIZONTAL_PADDING = 13
        private const val BODY_LAYOUT_WIDTH =
            CONTENT_WIDTH - BODY_HORIZONTAL_PADDING * 2
        private const val BODY_TEXT_SIZE = 13f

        private const val COLOR_GREEN = 0xFF208356.toInt()
        private const val COLOR_DARK_GREEN = 0xFF176B45.toInt()
        private const val COLOR_PALE_GREEN = 0xFFEAF4EE.toInt()
        private const val COLOR_INK = 0xFF24332B.toInt()
        private const val COLOR_MUTED = 0xFF75827A.toInt()
        private const val COLOR_BORDER = 0xFFDCE6DF.toInt()
        private const val COLOR_WHITE = 0xFFFFFFFF.toInt()
    }
}
