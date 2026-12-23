import 'package:flutter/material.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';

class KegiatanTile extends StatelessWidget {
  const KegiatanTile({
    super.key,
    required this.item,
    required this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final Kegiatan item;
  final VoidCallback onToggle;
  final VoidCallback? onEdit, onDelete;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Checkbox(value: item.selesai, onChanged: (_) => onToggle()),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  item.judul,
                  style: TextStyle(
                    decoration:
                        item.selesai ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (item.bukti != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.receipt_long,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ],
          ),
          subtitle: Text(
            '${item.tipe.name} - ${item.kategori} - ${formatMoney(item.nominal.toDouble())}',
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') onEdit?.call();
              if (value == 'hapus') onDelete?.call();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Ubah')),
              PopupMenuItem(value: 'hapus', child: Text('Hapus')),
            ],
          ),
        ),
      );
}
