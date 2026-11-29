"""Workstation presentation for the native YASB Codex usage widget."""

import math
import time

from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import QFrame, QGridLayout, QLabel, QVBoxLayout

from core.utils.qobject import is_valid_qobject
from core.widgets.yasb.codex_usage import CodexUsageWidget, UsageBar


class WorkstationCodexUsageWidget(CodexUsageWidget):
    def _format_values(self):
        values = super()._format_values()
        primary = self._window("primary")
        remaining = primary.get("remaining")
        reset_at = primary.get("resets_at")
        display = f"{values['primary_remaining']}%"

        if remaining == 0 and isinstance(reset_at, (int, float)) and reset_at > 0:
            seconds = reset_at - time.time()
            if seconds <= 0:
                display = "Reset due"
            elif seconds >= 3600:
                display = f"{int(seconds // 3600)}h to reset"
            else:
                display = f"{math.ceil(seconds / 60)}m to reset"
        elif isinstance(remaining, (int, float)) and 0 < remaining < 1:
            display = "<1%"

        values["primary_display"] = display
        return values

    @staticmethod
    def _duration_name(minutes, fallback):
        if minutes == 10080:
            return "Weekly allowance"
        if minutes == 300:
            return "5-hour allowance"
        return CodexUsageWidget._duration_name(minutes, fallback)

    @staticmethod
    def _align_table(section):
        grid = section.layout()
        grid.setHorizontalSpacing(10)
        grid.setVerticalSpacing(0)
        grid.setColumnStretch(0, 1)
        for row in range(grid.rowCount()):
            cell = grid.itemAtPosition(row, 1)
            if cell and cell.widget() is not grid.itemAtPosition(row, 0).widget():
                cell.widget().setAlignment(Qt.AlignmentFlag.AlignRight | Qt.AlignmentFlag.AlignVCenter)

    def _build_details_section(self):
        section = super()._build_details_section()
        section.setProperty("class", "details usage-table")
        self._align_table(section)
        return section

    def _build_section(self, name, fallback_title):
        section = QFrame()
        section.setProperty("class", f"section {name}")
        layout = QVBoxLayout(section)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.setSpacing(0)

        title = QLabel(fallback_title)
        title.setProperty("class", "title")
        layout.addWidget(title)
        progress = UsageBar(0, "unknown")
        layout.addWidget(progress)

        table = QFrame()
        table.setProperty("class", "usage-table allowance-table")
        grid = QGridLayout(table)
        grid.setContentsMargins(0, 0, 0, 0)
        layout.addWidget(table)

        used = QLabel(section)
        used.hide()
        widgets = {"frame": section, "title": title, "progress": progress, "used": used}
        for row, (key, caption) in enumerate((
            ("remaining", "Remaining"),
            ("reset", "Resets in"),
            ("date", "Next reset"),
        )):
            label = QLabel(caption)
            label.setProperty("class", "name")
            grid.addWidget(label, row, 0)
            value = QLabel("--")
            value.setProperty("class", key)
            grid.addWidget(value, row, 1)
            widgets[key] = value

        self._align_table(table)
        self._section_widgets[name] = widgets
        return section

    def _sync_menu(self):
        super()._sync_menu()
        if not is_valid_qobject(self._menu):
            return
        for name, widgets in self._section_widgets.items():
            if self._window(name):
                widgets["remaining"].setText(widgets["remaining"].text().removesuffix(" remaining"))
                widgets["reset"].setText(widgets["reset"].text().removeprefix("Resets in "))
