import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A reusable key-value row for detail pages.
/// Supports optional icons and clickable links.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final bool isLink;
  final VoidCallback? onLinkTap;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.isLink = false,
    this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    // ─── Layout with Icon ────────────────────────────────
    if (icon != null) {
      return Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                _buildValue(context),
              ],
            ),
          ),
        ],
      );
    }

    // ─── Standard Key-Value Layout ───────────────────────
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: _buildValue(context)),
        ],
      ),
    );
  }

  Widget _buildValue(BuildContext context) {
    if (isLink) {
      return InkWell(
        onTap: onLinkTap,
        child: Text(
          value,
          style: GoogleFonts.inter(
            color: Colors.blue,
            decoration: TextDecoration.underline,
          ),
        ),
      );
    }
    return Text(
      value,
      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }
}
