import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// The clock's calendar popup: a quiet month grid with both Gregorian and
// Shamsi (Iranian Solar Hijri) calendars in clean Latin/Finglish typography.
//
// BarWidget.qml owns the bar label and hands this panel the button to
// anchor against.
Panel {
  id: root
  moduleName: "io.github.acid-hastam.shamsi-clock"
  ipcTarget: "io.github.acid-hastam.shamsi-clock"
  manageIpc: false

  property var anchorItem: null

  // The bar tracks the widget mounted in its slot — BarWidget.qml — not this
  // nested panel.
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  // ---- Today. The wall clock keeps this honest across midnight so the
  //      highlight rolls over without the panel being reopened.
  property date today: new Date()
  readonly property string todayKey: Model.keyForDate(today)
  readonly property var todayJalali: Model.gregorianToJalali(today.getFullYear(), today.getMonth(), today.getDate())

  // ---- Calendar system: "gregorian" or "jalali" (Shamsi).
  readonly property string calendarSystem: Model.sanitizeCalendarSystem(setting("calendarSystem", "jalali"))
  readonly property bool isShamsi: calendarSystem === "jalali"
  readonly property bool showSecondaryDates: setting("showSecondaryDates", true) !== false

  // The month on screen, stored in the active calendar's coordinates.
  property int viewYear: isShamsi ? todayJalali.year : today.getFullYear()
  property int viewMonth: isShamsi ? todayJalali.month : today.getMonth()
  property real wheelAccumulator: 0

  readonly property bool viewingCurrentMonth: isShamsi
    ? (viewYear === todayJalali.year && viewMonth === todayJalali.month)
    : (viewYear === today.getFullYear() && viewMonth === today.getMonth())

  // Pinned to today in the active calendar system.
  readonly property real yearDone: isShamsi
    ? Model.jalaliYearProgress(todayJalali.year, todayJalali.month, todayJalali.day)
    : Model.yearProgress(today.getFullYear(), today.getMonth(), today.getDate())
  readonly property int yearDonePercent: isShamsi
    ? Model.jalaliYearProgressPercent(todayJalali.year, todayJalali.month, todayJalali.day)
    : Model.yearProgressPercent(today.getFullYear(), today.getMonth(), today.getDate())
  readonly property int activeTodayYear: isShamsi ? todayJalali.year : today.getFullYear()

  // Memento mori: stored in Gregorian year so switching calendar systems
  // never invalidates a saved birthYear.
  readonly property int birthYear: Model.parseBirthYear(setting("birthYear", 0), today.getFullYear())
  readonly property int age: Model.ageFromBirthYear(birthYear, today.getFullYear())
  readonly property int lifeExpectancy: Model.parseLifeExpectancy(setting("lifeExpectancy", 0))
  readonly property real lifeDone: Model.lifeProgress(age, lifeExpectancy)
  readonly property int lifeDonePercent: Model.lifeProgressPercent(age, lifeExpectancy)
  property bool editingLife: false

  // Week start is stored independently for each calendar system:
  // Gregorian follows the locale default (usually Monday), Shamsi defaults to Saturday.
  readonly property var labelLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property int weekStart: isShamsi
    ? Model.normalizedWeekStart(setting("jalaliWeekStartDay", null), 6)
    : Model.normalizedWeekStart(setting("weekStartDay", null), labelLocale.firstDayOfWeek)
  readonly property int nextWeekStart: isShamsi
    ? Model.toggledJalaliWeekStart(weekStart)
    : Model.toggledWeekStart(weekStart)
  readonly property string nextWeekStartLabel: strings.t("calendar.weekdayLong." + nextWeekStart)

  readonly property var weekdays: Model.weekdayOrder(weekStart)
  readonly property var weeks: isShamsi
    ? Model.jalaliMonthGrid(viewYear, viewMonth, weekStart, todayKey)
    : Model.monthGrid(viewYear, viewMonth, weekStart, todayKey)

  readonly property string heroPrimaryText: isShamsi
    ? strings.t("calendar.dayMonth").arg(String(todayJalali.day)).arg(shamsiMonthName(todayJalali.month))
    : strings.t("calendar.dayMonth").arg(gregorianMonthName(today.getMonth())).arg(String(today.getDate()))

  readonly property string heroSecondaryText: isShamsi
    ? (Model.shamsiWeekdayName(today.getDay()) + " • " + strings.t("calendar.fullDate").arg(String(today.getDate())).arg(gregorianMonthName(today.getMonth())).arg(String(today.getFullYear())))
    : strings.t("calendar.fullDate").arg(String(todayJalali.day)).arg(shamsiMonthName(todayJalali.month)).arg(String(todayJalali.year))

  readonly property string monthYearLabel: isShamsi
    ? strings.t("calendar.monthYear").arg(shamsiMonthName(viewMonth)).arg(String(viewYear))
    : strings.t("calendar.monthYear").arg(gregorianMonthName(viewMonth)).arg(String(viewYear))

  readonly property string secondaryRangeLabel: {
    var range = Model.secondaryMonthRange(calendarSystem, viewYear, viewMonth)
    var sName = isShamsi ? gregorianMonthName(range.startMonth) : shamsiMonthName(range.startMonth)
    var eName = isShamsi ? gregorianMonthName(range.endMonth) : shamsiMonthName(range.endMonth)
    if (range.startYear === range.endYear && range.startMonth === range.endMonth)
      return strings.t("calendar.rangeSingle").arg(sName).arg(String(range.startYear))
    if (range.startYear === range.endYear)
      return strings.t("calendar.rangeSameYear").arg(sName).arg(eName).arg(String(range.endYear))
    return strings.t("calendar.rangeCrossYear").arg(sName).arg(String(range.startYear)).arg(eName).arg(String(range.endYear))
  }

  readonly property color contentForeground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family

  readonly property int cellWidth: Style.space(52)
  readonly property int cellHeight: Style.space(38)
  readonly property int cellSpacing: Style.space(2)
  readonly property int weekColumnWidth: Style.space(32)
  readonly property int gutterWidth: Style.space(14)

  function shamsiMonthName(index) {
    return strings.t("calendar.shamsiMonth." + index)
  }

  function shamsiMonthShort(index) {
    return strings.t("calendar.shamsiMonthShort." + index)
  }

  function gregorianMonthName(index) {
    return strings.t("calendar.monthLong." + index)
  }

  function gregorianMonthShort(index) {
    return strings.t("calendar.monthShort." + index)
  }

  function weekdayLabel(weekday) {
    return strings.t("calendar.weekdayShort." + weekday)
  }

  function dayTooltipText(day) {
    var wd = isShamsi
      ? (Model.shamsiWeekdayName(day.weekday) + " (" + strings.t("calendar.weekdayLong." + day.weekday) + ")")
      : strings.t("calendar.weekdayLong." + day.weekday)
    var g = strings.t("calendar.fullDate").arg(String(day.day)).arg(gregorianMonthName(day.month)).arg(String(day.year))
    var j = strings.t("calendar.fullDate").arg(String(day.jDay)).arg(shamsiMonthName(day.jMonth)).arg(String(day.jYear))
    return isShamsi
      ? (wd + "\n" + j + "\n" + g)
      : (wd + "\n" + g + "\n" + j)
  }

  function open() {
    refresh()
    root.controller.show()
  }

  function close() {
    if (root.editingLife) root.cancelEditingLife()
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function refresh() {
    root.today = new Date()
    root.goToToday()
  }

  function resync() {
    clock.resync()
  }

  function goToToday() {
    if (root.isShamsi) {
      var j = Model.gregorianToJalali(today.getFullYear(), today.getMonth(), today.getDate())
      root.viewYear = j.year
      root.viewMonth = j.month
    } else {
      root.viewYear = today.getFullYear()
      root.viewMonth = today.getMonth()
    }
  }

  function moveMonth(delta) {
    var next = root.isShamsi
      ? Model.stepJalaliMonth(viewYear, viewMonth, delta)
      : Model.stepMonth(viewYear, viewMonth, delta)
    root.viewYear = next.year
    root.viewMonth = next.month
  }

  function moveYear(delta) {
    moveMonth(delta * 12)
  }

  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    for (var key in values) entry[key] = values[key]

    root.settings = entry
    if (root.hostWidget && "settings" in root.hostWidget) root.hostWidget.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function setCalendarSystem(system) {
    var next = Model.sanitizeCalendarSystem(system)
    if (next === root.calendarSystem) return

    var wasCurrent = root.viewingCurrentMonth
    var anchorYear = root.viewYear
    var anchorMonth = root.viewMonth

    persistSettings({ calendarSystem: next })

    if (wasCurrent) {
      if (next === "jalali") {
        var tj = Model.gregorianToJalali(today.getFullYear(), today.getMonth(), today.getDate())
        root.viewYear = tj.year
        root.viewMonth = tj.month
      } else {
        root.viewYear = today.getFullYear()
        root.viewMonth = today.getMonth()
      }
      return
    }

    // Preserve the approximate month being browsed when switching systems.
    if (next === "jalali") {
      var mappedJ = Model.gregorianToJalali(anchorYear, anchorMonth, 15)
      root.viewYear = mappedJ.year
      root.viewMonth = mappedJ.month
    } else {
      var mappedG = Model.jalaliToGregorian(anchorYear, anchorMonth, 15)
      root.viewYear = mappedG.year
      root.viewMonth = mappedG.month
    }
  }

  function toggleCalendarSystem() {
    setCalendarSystem(Model.toggledCalendarSystem(root.calendarSystem))
  }

  function toggleSecondaryDates() {
    persistSettings({ showSecondaryDates: !root.showSecondaryDates })
  }

  function setWeekStart(day) {
    var next = Model.normalizedWeekStart(day, root.weekStart)
    if (next === root.weekStart) return
    if (root.isShamsi)
      persistSettings({ jalaliWeekStartDay: Model.weekStartSettingName(next) })
    else
      persistSettings({ weekStartDay: Model.weekStartSettingName(next) })
  }

  function toggleWeekStart() {
    setWeekStart(root.nextWeekStart)
  }

  function startEditingLife() {
    root.editingLife = true
    Qt.callLater(function() {
      var content = panel.loadedContent
      if (!content) return
      var bornField = content.bornField
      var expectancyField = content.expectancyField
      bornField.text = root.birthYear > 0 ? String(root.birthYear) : ""
      expectancyField.text = String(root.lifeExpectancy)
      bornField.selectAll()
      bornField.forceActiveFocus()
    })
  }

  function cancelEditingLife() {
    root.editingLife = false
    Qt.callLater(function() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() })
  }

  function handleLifeKey(event, other) {
    if (event.key === Qt.Key_Escape) {
      root.cancelEditingLife()
      event.accepted = true
    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.commitLife()
      event.accepted = true
    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
      other.selectAll()
      other.forceActiveFocus()
      event.accepted = true
    }
  }

  function clearLife() {
    if (root.birthYear <= 0) return
    persistSettings({ birthYear: 0 })
  }

  function commitLife() {
    var content = panel.loadedContent
    if (!content) return
    var bornField = content.bornField
    var expectancyField = content.expectancyField
    var born = Model.parseBirthYear(bornField.text, today.getFullYear())
    var span = Model.parseLifeExpectancy(expectancyField.text)
    if (born !== root.birthYear || span !== root.lifeExpectancy)
      persistSettings({ birthYear: born, lifeExpectancy: span })
    cancelEditingLife()
  }

  WallClock {
    id: clock
    onDateChanged: {
      if (Model.keyForDate(clock.date) === String(root.todayKey)) return
      var followToday = root.viewingCurrentMonth
      root.today = clock.date
      if (followToday) root.goToToday()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(560))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias bornField: bornField
      property alias expectancyField: expectancyField
      implicitHeight: calendarColumn.implicitHeight
      anchors.fill: parent
      blocked: root.editingLife
      onMoveRequested: function(dx, dy) {
        if (dx !== 0) root.moveMonth(dx)
        if (dy !== 0) root.moveYear(dy)
      }
      onActivateRequested: root.goToToday()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) {
        if (t === "[") root.moveMonth(-1)
        else if (t === "]") root.moveMonth(1)
        else if (t === "{") root.moveYear(-1)
        else if (t === "}") root.moveYear(1)
        else if (t === "t" || t === "T") root.goToToday()
        else if (t === "w" || t === "W") root.toggleWeekStart()
        else if (t === "c" || t === "C" || t === "s" || t === "S") root.toggleCalendarSystem()
        else if (t === "d" || t === "D") root.toggleSecondaryDates()
      }

      Flickable {
        id: calendarScroll
        anchors.fill: parent
        contentWidth: calendarColumn.width
        contentHeight: calendarColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height || contentWidth > width

        Column {
          id: calendarColumn
          width: Math.max(calendarScroll.width, gridColumn.width)
          spacing: Style.space(8)

          // ---- Hero: today in the active calendar, with a quiet secondary
          //      equivalent date right beneath it. Clicking the hero jumps
          //      back to today; clicking the secondary line switches calendar.
          Item {
            width: parent.width
            height: heroColumn.implicitHeight

            Column {
              id: heroColumn
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: Style.space(2)

              Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: heroRow.implicitWidth
                height: heroRow.implicitHeight

                Row {
                  id: heroRow
                  spacing: Style.space(22)

                  Text {
                    anchors.baseline: heroDate.baseline
                    textFormat: Text.PlainText
                    text: "󰃭"
                    color: heroMouse.containsMouse
                      ? Style.hoverStateColor(root.contentForeground, Commons.Color.accent)
                      : root.contentForeground
                    font.family: root.contentFontFamily
                    font.pixelSize: 48
                  }

                  Text {
                    id: heroDate
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.heroPrimaryText
                    color: heroMouse.containsMouse
                      ? Style.hoverStateColor(root.contentForeground, Commons.Color.accent)
                      : root.contentForeground
                    font.family: root.contentFontFamily
                    font.pixelSize: 52
                    font.bold: true
                  }
                }

                MouseArea {
                  id: heroMouse
                  anchors.fill: parent
                  enabled: !root.viewingCurrentMonth
                  hoverEnabled: enabled
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.goToToday()

                  PanelToolTip {
                    visible: heroMouse.containsMouse
                    text: Commons.I18n.t("clock.backToToday")
                    fontFamily: root.contentFontFamily
                  }
                }
              }

              Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: secondaryHeroText.implicitWidth + Style.space(16)
                height: secondaryHeroText.implicitHeight + Style.space(4)

                Text {
                  id: secondaryHeroText
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: root.heroSecondaryText
                  color: secondaryHeroMouse.containsMouse
                    ? Style.hoverStateColor(root.contentForeground, Commons.Color.accent)
                    : Qt.darker(root.contentForeground, 1.55)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.letterSpacing: 0.8
                }

                MouseArea {
                  id: secondaryHeroMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.toggleCalendarSystem()

                  PanelToolTip {
                    visible: secondaryHeroMouse.containsMouse
                    text: root.isShamsi ? strings.t("calendar.switchToGregorian") : strings.t("calendar.switchToShamsi")
                    fontFamily: root.contentFontFamily
                  }
                }
              }
            }
          }

          // ---- Year progress rail (active calendar year).
          Item {
            width: parent.width
            height: yearBlock.y + yearBlock.height

            Item {
              id: yearBlock
              y: Style.space(4)
              anchors.horizontalCenter: parent.horizontalCenter
              width: gridColumn.width
              height: Math.max(yearLabel.implicitHeight, Style.space(10))

              TapHandler {
                enabled: !root.editingLife
                onDoubleTapped: root.startEditingLife()
              }

              Row {
                visible: root.editingLife
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(10)

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: Commons.I18n.t("clock.born")
                  textFormat: Text.PlainText
                  color: Qt.darker(root.contentForeground, 1.5)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.letterSpacing: 1
                }

                TextField {
                  id: bornField
                  width: Style.space(70)
                  anchors.verticalCenter: parent.verticalCenter
                  placeholderText: Commons.I18n.t("clock.year")
                  foreground: root.contentForeground
                  font.family: root.contentFontFamily
                  inputMethodHints: Qt.ImhDigitsOnly

                  Keys.onPressed: function(event) { root.handleLifeKey(event, expectancyField) }
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  leftPadding: Style.space(6)
                  text: Commons.I18n.t("clock.liveTo")
                  textFormat: Text.PlainText
                  color: Qt.darker(root.contentForeground, 1.5)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.letterSpacing: 1
                }

                TextField {
                  id: expectancyField
                  width: Style.space(60)
                  anchors.verticalCenter: parent.verticalCenter
                  placeholderText: "90"
                  foreground: root.contentForeground
                  font.family: root.contentFontFamily
                  inputMethodHints: Qt.ImhDigitsOnly

                  Keys.onPressed: function(event) { root.handleLifeKey(event, bornField) }
                }
              }

              Text {
                id: yearLabel
                textFormat: Text.PlainText
                visible: !root.editingLife
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: String(root.activeTodayYear)
                color: Qt.darker(root.contentForeground, 1.5)
                font.family: root.contentFontFamily
                font.pixelSize: Style.font.bodySmall
                font.letterSpacing: 1
              }

              Text {
                id: yearPercent
                textFormat: Text.PlainText
                visible: !root.editingLife
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: String(root.yearDonePercent) + "%"
                color: root.contentForeground
                font.family: root.contentFontFamily
                font.pixelSize: Style.font.bodySmall
              }

              Rectangle {
                id: yearTrack
                visible: !root.editingLife
                anchors.left: yearLabel.right
                anchors.right: yearPercent.left
                anchors.leftMargin: Style.space(12)
                anchors.rightMargin: Style.space(12)
                anchors.verticalCenter: parent.verticalCenter
                height: Style.space(6)
                radius: Style.cornerRadius > 0 ? height / 2 : 0
                color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.12)

                Rectangle {
                  width: Math.round(parent.width * root.yearDone)
                  height: parent.height
                  radius: parent.radius
                  color: Style.selectedStateColor(root.contentForeground, Commons.Color.accent)

                  Behavior on width { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
                }
              }
            }
          }

          // ---- Optional memento mori rail.
          Item {
            visible: root.birthYear > 0
            width: parent.width
            height: visible ? lifeBlock.height : 0

            Item {
              id: lifeBlock
              anchors.horizontalCenter: parent.horizontalCenter
              width: gridColumn.width
              height: Math.max(lifeLabel.implicitHeight, Style.space(10))

              Text {
                id: lifeLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Commons.I18n.t("clock.life")
                textFormat: Text.PlainText
                color: Qt.darker(root.contentForeground, 1.5)
                font.family: root.contentFontFamily
                font.pixelSize: Style.font.bodySmall
                font.letterSpacing: 1
              }

              Text {
                id: lifePercent
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: String(root.lifeDonePercent) + "%"
                color: root.contentForeground
                font.family: root.contentFontFamily
                font.pixelSize: Style.font.bodySmall
              }

              Rectangle {
                anchors.left: lifeLabel.right
                anchors.right: lifePercent.left
                anchors.leftMargin: Style.space(12)
                anchors.rightMargin: Style.space(12)
                anchors.verticalCenter: parent.verticalCenter
                height: Style.space(6)
                radius: Style.cornerRadius > 0 ? height / 2 : 0
                color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.12)

                Rectangle {
                  width: Math.round(parent.width * root.lifeDone)
                  height: parent.height
                  radius: parent.radius
                  color: Style.selectedStateColor(root.contentForeground, Commons.Color.accent)

                  Behavior on width { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
                }
              }

              TapHandler {
                onDoubleTapped: root.clearLife()
              }

              MouseArea {
                id: lifeMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton

                PanelToolTip {
                  visible: lifeMouse.containsMouse
                  text: "Memento Mori"
                  fontFamily: root.contentFontFamily
                }
              }
            }
          }

          // ---- Month grid: fixed six rows of seven days with subtle
          //      secondary day numbers in the corner.
          Item {
            width: parent.width
            height: gridColumn.y + gridColumn.height

            WheelHandler {
              onWheel: function(event) {
                var wheel = Util.wheelSteps(root.wheelAccumulator, event.angleDelta.y)
                root.wheelAccumulator = wheel.remainder
                if (wheel.steps !== 0) root.moveMonth(-wheel.steps)
              }
            }

            Column {
              id: gridColumn
              y: Style.space(14)
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: Style.space(3)

              Row {
                id: headerRow
                spacing: root.cellSpacing

                Rectangle {
                  width: root.weekColumnWidth
                  height: Style.space(16)
                  radius: Style.cornerRadius
                  color: weekStartMouse.containsMouse
                    ? Style.hoverFillFor(root.contentForeground, Commons.Color.accent)
                    : "transparent"

                  Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: strings.t("calendar.weekLabel")
                    color: weekStartMouse.containsMouse
                      ? Style.hoverStateColor(root.contentForeground, Commons.Color.accent)
                      : Qt.darker(root.contentForeground, 1.9)
                    font.family: root.contentFontFamily
                    font.pixelSize: Style.font.caption
                    font.letterSpacing: 1
                    font.bold: true
                  }

                  MouseArea {
                    id: weekStartMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleWeekStart()
                  }

                  PanelToolTip {
                    visible: weekStartMouse.containsMouse
                    text: strings.t("calendar.startWeeksOn").arg(root.nextWeekStartLabel)
                    fontFamily: root.contentFontFamily
                  }
                }

                Item {
                  width: root.gutterWidth
                  height: Style.space(16)
                }

                Repeater {
                  model: root.weekdays

                  Text {
                    textFormat: Text.PlainText
                    required property var modelData
                    width: root.cellWidth
                    height: Style.space(16)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.weekdayLabel(modelData)
                    color: root.isShamsi && modelData === 5
                      ? Qt.darker(root.contentForeground, 1.35)
                      : Qt.darker(root.contentForeground, 1.5)
                    font.family: root.contentFontFamily
                    font.pixelSize: Style.font.caption
                    font.letterSpacing: 1
                    font.bold: true
                  }
                }
              }

              Repeater {
                model: root.weeks

                Row {
                  required property var modelData
                  spacing: root.cellSpacing

                  Text {
                    textFormat: Text.PlainText
                    width: root.weekColumnWidth
                    height: root.cellHeight
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: String(modelData.week)
                    color: Qt.darker(root.contentForeground, 1.9)
                    font.family: root.contentFontFamily
                    font.pixelSize: Style.font.caption
                  }

                  Item {
                    width: root.gutterWidth
                    height: root.cellHeight
                  }

                  Repeater {
                    model: modelData.days

                    Rectangle {
                      id: dayCell
                      required property var modelData
                      readonly property int primaryDay: root.isShamsi ? modelData.jDay : modelData.day
                      readonly property int secondaryDay: root.isShamsi ? modelData.day : modelData.jDay
                      readonly property bool secondaryMonthStart: secondaryDay === 1

                      width: root.cellWidth
                      height: root.cellHeight
                      radius: Style.cornerRadius
                      color: dayHover.containsMouse
                        ? Style.hoverFillFor(root.contentForeground, Commons.Color.accent)
                        : "transparent"
                      border.width: modelData.today ? Style.spacing.hairline : 0
                      border.color: Style.normalBorderFor(root.contentForeground, Commons.Color.accent)

                      Text {
                        textFormat: Text.PlainText
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: root.showSecondaryDates
                          ? (LayoutMirroring.enabled ? Style.space(5) : -Style.space(5))
                          : 0
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: root.showSecondaryDates ? -Style.space(4) : 0
                        text: String(dayCell.primaryDay)
                        color: dayCell.modelData.inMonth
                          ? (dayCell.modelData.weekend ? Qt.darker(root.contentForeground, 1.45) : root.contentForeground)
                          : Qt.darker(root.contentForeground, 2.2)
                        font.family: root.contentFontFamily
                        font.pixelSize: Style.font.body
                        font.bold: dayCell.modelData.today
                      }

                      Text {
                        visible: root.showSecondaryDates
                        textFormat: Text.PlainText
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: Style.space(5)
                        anchors.bottomMargin: Style.space(2)
                        text: String(dayCell.secondaryDay)
                        color: dayCell.secondaryMonthStart && dayCell.modelData.inMonth
                          ? Style.selectedStateColor(root.contentForeground, Commons.Color.accent)
                          : (dayCell.modelData.inMonth ? root.contentForeground : Qt.darker(root.contentForeground, 1.7))
                        opacity: dayCell.secondaryMonthStart
                          ? (dayCell.modelData.inMonth ? 0.85 : 0.4)
                          : (dayCell.modelData.inMonth ? 0.42 : 0.24)
                        font.family: root.contentFontFamily
                        font.pixelSize: Math.max(8, Style.font.caption - 1)
                        font.bold: dayCell.secondaryMonthStart
                      }

                      MouseArea {
                        id: dayHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton

                        PanelToolTip {
                          visible: dayHover.containsMouse
                          text: root.dayTooltipText(dayCell.modelData)
                          fontFamily: root.contentFontFamily
                        }
                      }
                    }
                  }
                }
              }
            }

            // Hairline down the week-number gutter.
            Rectangle {
              readonly property real gutterOffset: root.weekColumnWidth + root.cellSpacing + Math.round((root.gutterWidth - width) / 2)
              x: LayoutMirroring.enabled
                ? gridColumn.x + gridColumn.width - gutterOffset - width
                : gridColumn.x + gutterOffset
              y: gridColumn.y + headerRow.height + gridColumn.spacing
              width: Style.spacing.hairline
              height: gridColumn.height - headerRow.height - gridColumn.spacing
              color: root.contentForeground
              opacity: 0.1
            }
          }

          // ---- Month stepping rail, plus quiet secondary month range.
          Item {
            width: parent.width
            height: monthNav.height

            Item {
              id: monthNav
              anchors.horizontalCenter: parent.horizontalCenter
              width: gridColumn.width
              height: monthTitleCol.implicitHeight + Style.space(8)

              Column {
                id: monthTitleCol
                anchors.centerIn: parent
                spacing: Style.space(1)

                Text {
                  id: monthLabel
                  textFormat: Text.PlainText
                  width: Style.space(280)
                  horizontalAlignment: Text.AlignHCenter
                  text: root.monthYearLabel.toUpperCase()
                  color: Qt.darker(root.contentForeground, 1.35)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.body
                  font.letterSpacing: 1
                }

                Text {
                  id: secondaryMonthLabel
                  textFormat: Text.PlainText
                  width: Style.space(280)
                  horizontalAlignment: Text.AlignHCenter
                  text: root.secondaryRangeLabel
                  color: Qt.darker(root.contentForeground, 1.85)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.caption
                  font.letterSpacing: 0.6
                }
              }

              PanelActionButton {
                anchors.left: parent.left
                anchors.leftMargin: -Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                iconText: Commons.I18n.rightToLeft ? "󰅂" : "󰅁"
                tooltipText: Commons.I18n.t("clock.previousMonth")
                foreground: root.contentForeground
                fontFamily: root.contentFontFamily
                onClicked: root.moveMonth(-1)
              }

              PanelActionButton {
                anchors.right: parent.right
                anchors.rightMargin: -Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                iconText: Commons.I18n.rightToLeft ? "󰅁" : "󰅂"
                tooltipText: Commons.I18n.t("clock.nextMonth")
                foreground: root.contentForeground
                fontFamily: root.contentFontFamily
                onClicked: root.moveMonth(1)
              }
            }
          }

          // ---- Quiet segmented switch: Gregorian | Shamsi.
          Item {
            width: parent.width
            height: switcher.height + Style.space(4)

            Rectangle {
              id: switcher
              readonly property int optionWidth: Style.space(104)
              readonly property int pad: Style.space(2)
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              width: optionWidth * 2 + pad * 2
              height: Style.space(28)
              radius: Style.cornerRadius > 0 ? height / 2 : 0
              color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.05)
              border.width: Style.spacing.hairline
              border.color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.14)

              Rectangle {
                id: switcherThumb
                y: switcher.pad
                x: root.isShamsi ? (switcher.pad + switcher.optionWidth) : switcher.pad
                width: switcher.optionWidth
                height: switcher.height - switcher.pad * 2
                radius: Style.cornerRadius > 0 ? height / 2 : 0
                color: Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.14)
                border.width: Style.spacing.hairline
                border.color: Style.normalBorderFor(root.contentForeground, Commons.Color.accent)

                Behavior on x {
                  NumberAnimation {
                    duration: Style.duration(160)
                    easing.type: Easing.OutCubic
                  }
                }
              }

              Item {
                x: switcher.pad
                y: switcher.pad
                width: switcher.optionWidth
                height: switcher.height - switcher.pad * 2

                Text {
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: strings.t("calendar.gregorian")
                  color: !root.isShamsi
                    ? root.contentForeground
                    : (gregBtnMouse.containsMouse ? root.contentForeground : Qt.darker(root.contentForeground, 1.65))
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.caption
                  font.letterSpacing: 0.6
                  font.bold: !root.isShamsi
                }

                MouseArea {
                  id: gregBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.setCalendarSystem("gregorian")
                }
              }

              Item {
                x: switcher.pad + switcher.optionWidth
                y: switcher.pad
                width: switcher.optionWidth
                height: switcher.height - switcher.pad * 2

                Text {
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: strings.t("calendar.shamsi")
                  color: root.isShamsi
                    ? root.contentForeground
                    : (shamsiBtnMouse.containsMouse ? root.contentForeground : Qt.darker(root.contentForeground, 1.65))
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.caption
                  font.letterSpacing: 0.6
                  font.bold: root.isShamsi
                }

                MouseArea {
                  id: shamsiBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.setCalendarSystem("jalali")
                }
              }
            }
          }
        }
      }
    }
  }
}
