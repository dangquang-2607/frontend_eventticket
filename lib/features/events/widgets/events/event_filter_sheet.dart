import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Kết quả bộ lọc trả về khi nhấn "Lọc kết quả"
class EventFilterResult {
  final int year;
  final List<int> selectedMonths;
  final List<String> selectedStatuses;
  final double maxPrice;

  const EventFilterResult({
    required this.year,
    required this.selectedMonths,
    required this.selectedStatuses,
    required this.maxPrice,
  });

  bool get isEmpty =>
      selectedMonths.isEmpty && selectedStatuses.isEmpty && maxPrice == 0;

  @override
  String toString() =>
      'EventFilterResult(year: $year, months: $selectedMonths, '
      'statuses: $selectedStatuses, maxPrice: $maxPrice)';
}

/// Hiển thị bottom sheet bộ lọc sự kiện.
/// Trả về [EventFilterResult] hoặc null nếu đóng mà không lọc.
Future<EventFilterResult?> showEventFilterSheet(
  BuildContext context, {
  EventFilterResult? initialFilter,
}) {
  return showModalBottomSheet<EventFilterResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _EventFilterSheet(initialFilter: initialFilter),
  );
}

// ---------------------------------------------------------------------------

class _EventFilterSheet extends StatefulWidget {
  final EventFilterResult? initialFilter;

  const _EventFilterSheet({this.initialFilter});

  @override
  State<_EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends State<_EventFilterSheet> {
  static const _primaryBlue = Color(0xFF1A73E8);
  static const _maxPrice = 10000000.0;

  late int _year;
  late List<int> _selectedMonths;
  late List<String> _selectedStatuses;
  late double _maxPriceValue;

  static const List<String> _statusOptions = [
    'Sắp mở bán',
    'Đang mở bán',
    'Đã hết thời gian đăng ký',
  ];

  @override
  void initState() {
    super.initState();
    final init = widget.initialFilter;
    _year = init?.year ?? DateTime.now().year;
    _selectedMonths = List<int>.from(init?.selectedMonths ?? []);
    _selectedStatuses = List<String>.from(init?.selectedStatuses ?? []);
    _maxPriceValue = init?.maxPrice ?? 0;
  }

  void _toggleMonth(int month) {
    setState(() {
      // Chỉ chọn 1 tháng — bấm lại cùng tháng thì bỏ chọn
      if (_selectedMonths.contains(month)) {
        _selectedMonths.clear();
      } else {
        _selectedMonths
          ..clear()
          ..add(month);
      }
    });
  }

  void _toggleStatus(String status) {
    setState(() {
      if (_selectedStatuses.contains(status)) {
        _selectedStatuses.remove(status);
      } else {
        _selectedStatuses.add(status);
      }
    });
  }

  void _resetAll() {
    setState(() {
      _year = DateTime.now().year;
      _selectedMonths.clear();
      _selectedStatuses.clear();
      _maxPriceValue = 0;
    });
  }

  void _applyFilter() {
    Navigator.of(context).pop(
      EventFilterResult(
        year: _year,
        selectedMonths: List.unmodifiable(_selectedMonths),
        selectedStatuses: List.unmodifiable(_selectedStatuses),
        maxPrice: _maxPriceValue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Container(
      // Chiều cao tối đa 90% màn hình
      constraints: BoxConstraints(maxHeight: mq.size.height * 0.90),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Scrollable content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FilterHeader(onClose: () => Navigator.of(context).pop()),
                  const _Divider(),
                  _TimeSection(
                    year: _year,
                    selectedMonths: _selectedMonths,
                    onYearChanged: (y) => setState(() => _year = y),
                    onMonthToggled: _toggleMonth,
                    primaryColor: _primaryBlue,
                  ),
                  const _Divider(),
                  _StatusSection(
                    options: _statusOptions,
                    selected: _selectedStatuses,
                    onToggle: _toggleStatus,
                    primaryColor: _primaryBlue,
                  ),
                  const _Divider(),
                  _PriceSliderSection(
                    value: _maxPriceValue,
                    max: _maxPrice,
                    onChanged: (v) => setState(() => _maxPriceValue = v),
                    primaryColor: _primaryBlue,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          // Footer — bên ngoài scroll để luôn hiển thị
          _FilterFooter(
            primaryColor: _primaryBlue,
            onReset: _resetAll,
            onApply: _applyFilter,
          ),
          SizedBox(height: mq.padding.bottom + 8),
        ],
      ),
    );
  }
}

// Header

class _FilterHeader extends StatelessWidget {
  final VoidCallback onClose;
  const _FilterHeader({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Bộ lọc',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
              letterSpacing: -0.3,
            ),
          ),
          InkWell(
            onTap: onClose,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close_rounded,
                size: 20,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Divider

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
    );
  }
}

// Bộ lọc thời gian

class _TimeSection extends StatelessWidget {
  final int year;
  final List<int> selectedMonths;
  final ValueChanged<int> onYearChanged;
  final ValueChanged<int> onMonthToggled;
  final Color primaryColor;

  const _TimeSection({
    required this.year,
    required this.selectedMonths,
    required this.onYearChanged,
    required this.onMonthToggled,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thời gian',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 16),
          // Year selector
          Row(
            children: [
              Text(
                '$year',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const Spacer(),
              _YearArrow(
                icon: Icons.chevron_left_rounded,
                onTap: () => onYearChanged(year - 1),
              ),
              const SizedBox(width: 4),
              _YearArrow(
                icon: Icons.chevron_right_rounded,
                onTap: () => onYearChanged(year + 1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Month grid
          _MonthGrid(
            selectedMonths: selectedMonths,
            onToggle: onMonthToggled,
            primaryColor: primaryColor,
          ),
        ],
      ),
    );
  }
}

class _YearArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _YearArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 22, color: Colors.grey.shade700),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final List<int> selectedMonths;
  final ValueChanged<int> onToggle;
  final Color primaryColor;

  const _MonthGrid({
    required this.selectedMonths,
    required this.onToggle,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 2.2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: 12,
      itemBuilder: (_, i) {
        final month = i + 1;
        final isSelected = selectedMonths.contains(month);
        return _MonthButton(
          month: month,
          isSelected: isSelected,
          primaryColor: primaryColor,
          onTap: () => onToggle(month),
        );
      },
    );
  }
}

class _MonthButton extends StatelessWidget {
  final int month;
  final bool isSelected;
  final Color primaryColor;
  final VoidCallback onTap;

  const _MonthButton({
    required this.month,
    required this.isSelected,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: isSelected ? primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected ? primaryColor : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Text(
            'Tháng $month',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}

// Bộ lọc trạng thái

class _StatusSection extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final ValueChanged<String> onToggle;
  final Color primaryColor;

  const _StatusSection({
    required this.options,
    required this.selected,
    required this.onToggle,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trạng thái',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 12),
          ...options.map(
            (s) => _StatusCheckbox(
              label: s,
              isChecked: selected.contains(s),
              primaryColor: primaryColor,
              onToggle: () => onToggle(s),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCheckbox extends StatelessWidget {
  final String label;
  final bool isChecked;
  final Color primaryColor;
  final VoidCallback onToggle;

  const _StatusCheckbox({
    required this.label,
    required this.isChecked,
    required this.primaryColor,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isChecked ? primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isChecked ? primaryColor : Colors.grey.shade400,
                    width: 1.5,
                  ),
                ),
                child: isChecked
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                  color: isChecked
                      ? const Color(0xFF1A1A2E)
                      : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bộ lọc giá

class _PriceSliderSection extends StatelessWidget {
  final double value;
  final double max;
  final ValueChanged<double> onChanged;
  final Color primaryColor;

  const _PriceSliderSection({
    required this.value,
    required this.max,
    required this.onChanged,
    required this.primaryColor,
  });

  String _format(double v) {
    if (v == 0) return '0đ';
    final fmt = NumberFormat('#,###', 'vi_VN');
    return '${fmt.format(v.round())}đ';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Giá bán',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: primaryColor,
              inactiveTrackColor: Colors.grey.shade200,
              thumbColor: primaryColor,
              overlayColor: primaryColor.withValues(alpha: 0.12),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: max,
              divisions: 100,
              onChanged: onChanged,
            ),
          ),
          // Giá hiển thị bên dưới slider
          Text(
            _format(value),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}

// Footer

class _FilterFooter extends StatelessWidget {
  final Color primaryColor;
  final VoidCallback onReset;
  final VoidCallback onApply;

  const _FilterFooter({
    required this.primaryColor,
    required this.onReset,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Nút Xóa bộ lọc
          Expanded(
            child: OutlinedButton(
              onPressed: onReset,
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: BorderSide(color: primaryColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Xóa bộ lọc',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Nút Lọc kết quả
          Expanded(
            child: ElevatedButton(
              onPressed: onApply,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Lọc kết quả',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
