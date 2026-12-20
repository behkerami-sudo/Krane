import QtQuick

// Lightweight 5x7 dot-matrix bitmap text renderer (Nothing OS aesthetic).
// Paints strictly once via Canvas when text/color/size changes — zero idle CPU/GPU cost on MT8183.
Item {
    id: root
    property string text: ""
    property color dotColor: "#151618"
    property real dotSize: 2.2
    property real dotStep: 3.1
    property int charGap: 1      // gap in dot columns between characters
    property int lineGap: 2      // gap in dot rows between lines
    property int align: Text.AlignLeft // Text.AlignLeft | Text.AlignHCenter | Text.AlignRight
    property bool squareDots: false
    property bool thinFont: false // lighter 5x7 variant for wide flight/subtitle readouts

    readonly property var lines: String(root.text || "").toUpperCase().split("\n")

    function glyphFor(ch) {
        const g = {
            "0": ["01110","10001","10011","10101","11001","10001","01110"],
            "1": ["00100","01100","00100","00100","00100","00100","01110"],
            "2": ["01110","10001","00001","00110","01000","10000","11111"],
            "3": ["11110","00001","00001","01110","00001","00001","11110"],
            "4": ["00010","00110","01010","10010","11111","00010","00010"],
            "5": ["11111","10000","10000","11110","00001","00001","11110"],
            "6": ["01110","10000","10000","11110","10001","10001","01110"],
            "7": ["11111","00001","00010","00100","01000","01000","01000"],
            "8": ["01110","10001","10001","01110","10001","10001","01110"],
            "9": ["01110","10001","10001","01111","00001","00001","01110"],
            "A": ["01110","10001","10001","11111","10001","10001","10001"],
            "B": ["11110","10001","10001","11110","10001","10001","11110"],
            "C": ["01110","10001","10000","10000","10000","10001","01110"],
            "D": ["11100","10010","10001","10001","10001","10010","11100"],
            "E": ["11111","10000","10000","11110","10000","10000","11111"],
            "F": ["11111","10000","10000","11110","10000","10000","10000"],
            "G": ["01110","10001","10000","10111","10001","10001","01110"],
            "H": ["10001","10001","10001","11111","10001","10001","10001"],
            "I": ["01110","00100","00100","00100","00100","00100","01110"],
            "J": ["00111","00010","00010","00010","10010","10010","01100"],
            "K": ["10001","10010","10100","11000","10100","10010","10001"],
            "L": ["10000","10000","10000","10000","10000","10000","11111"],
            "M": ["10001","11011","10101","10101","10001","10001","10001"],
            "N": ["10001","11001","10101","10011","10001","10001","10001"],
            "O": ["01110","10001","10001","10001","10001","10001","01110"],
            "P": ["11110","10001","10001","11110","10000","10000","10000"],
            "Q": ["01110","10001","10001","10001","10101","10010","01101"],
            "R": ["11110","10001","10001","11110","10100","10010","10001"],
            "S": ["01111","10000","10000","01110","00001","00001","11110"],
            "T": ["11111","00100","00100","00100","00100","00100","00100"],
            "U": ["10001","10001","10001","10001","10001","10001","01110"],
            "V": ["10001","10001","10001","10001","10001","01010","00100"],
            "W": ["10001","10001","10001","10101","10101","11011","10001"],
            "X": ["10001","10001","01010","00100","01010","10001","10001"],
            "Y": ["10001","10001","01010","00100","00100","00100","00100"],
            "Z": ["11111","00001","00010","00100","01000","10000","11111"],
            ":": ["000","000","010","000","010","000","000"],
            ".": ["000","000","000","000","000","010","010"],
            ",": ["000","000","000","000","010","010","100"],
            "+": ["00000","00100","00100","11111","00100","00100","00000"],
            "-": ["00000","00000","00000","11111","00000","00000","00000"],
            "/": ["00001","00010","00010","00100","01000","01000","10000"],
            "°": ["0110","1001","0110","0000","0000","0000","0000"],
            "%": ["11001","11010","00010","00100","01000","01011","10011"],
            "!": ["010","010","010","010","010","000","010"],
            " ": ["000","000","000","000","000","000","000"]
        }
        return g[ch] !== undefined ? g[ch] : g[" "]
    }

    function lineCols(str) {
        let total = 0
        for (let i = 0; i < str.length; ++i) {
            const bm = glyphFor(str[i])
            total += bm[0].length
            if (i < str.length - 1) total += root.charGap
        }
        return Math.max(1, total)
    }

    readonly property int maxCols: {
        let m = 1
        for (let i = 0; i < root.lines.length; ++i) {
            m = Math.max(m, lineCols(root.lines[i]))
        }
        return m
    }
    readonly property int totalRows: Math.max(1, root.lines.length * 7 + (root.lines.length - 1) * root.lineGap)

    implicitWidth: Math.ceil(maxCols * dotStep)
    implicitHeight: Math.ceil(totalRows * dotStep)
    width: implicitWidth
    height: implicitHeight

    onTextChanged: canvas.requestPaint()
    onDotColorChanged: canvas.requestPaint()
    onDotSizeChanged: canvas.requestPaint()
    onDotStepChanged: canvas.requestPaint()
    onCharGapChanged: canvas.requestPaint()
    onLineGapChanged: canvas.requestPaint()
    onAlignChanged: canvas.requestPaint()
    onSquareDotsChanged: canvas.requestPaint()
    onThinFontChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.fillStyle = root.dotColor.toString()

            const r = root.thinFont ? (root.dotSize * 0.42) : (root.dotSize * 0.5)
            const sz = r * 2.0
            const step = root.dotStep

            for (let li = 0; li < root.lines.length; ++li) {
                const line = root.lines[li]
                const cols = root.lineCols(line)
                let colOffset = 0
                if (root.align === Text.AlignHCenter) colOffset = (root.maxCols - cols) / 2.0
                else if (root.align === Text.AlignRight) colOffset = root.maxCols - cols

                const rowOffset = li * (7 + root.lineGap)
                let cursor = colOffset

                for (let ci = 0; ci < line.length; ++ci) {
                    const bm = root.glyphFor(line[ci])
                    const w = bm[0].length
                    for (let ry = 0; ry < 7; ++ry) {
                        const rowStr = bm[ry]
                        for (let cx = 0; cx < w; ++cx) {
                            if (rowStr[cx] === "1") {
                                const px = (cursor + cx + 0.5) * step
                                const py = (rowOffset + ry + 0.5) * step
                                if (root.squareDots) {
                                    ctx.fillRect(px - r, py - r, sz, sz)
                                } else {
                                    ctx.beginPath()
                                    ctx.arc(px, py, r, 0, Math.PI * 2)
                                    ctx.fill()
                                }
                            }
                        }
                    }
                    cursor += w + root.charGap
                }
            }
        }
    }
}
