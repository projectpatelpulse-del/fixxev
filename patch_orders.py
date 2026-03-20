import re

with open("fixxev-crm/lib/screens/orders_screen.dart", "r") as f:
    content = f.read()

# 1. Update comment
content = content.replace(
    "String _selectedFilter = 'All'; // All, Online, Franchise, Offline",
    "String _selectedFilter = 'All'; // All, Online, Franchise, Offline, Warehouse"
)

# 2. Add Warehouse filter tab
old_filter = """      {
        'label': 'Offline',
        'icon': Icons.shopping_bag_outlined,
        'count': _orders.where((o) => o['source'] == 'Offline').length,
      },
    ];"""

new_filter = """      {
        'label': 'Offline',
        'icon': Icons.shopping_bag_outlined,
        'count': _orders.where((o) => o['source'] == 'Offline').length,
      },
      {
        'label': 'Warehouse',
        'icon': Icons.warehouse_outlined,
        'count': _orders.where((o) => o['source'] == 'Warehouse').length,
      },
    ];"""
content = content.replace(old_filter, new_filter)


# 3. Add Warehouse to create order dropdown
content = content.replace(
    "items: ['Offline', 'Franchise']",
    "items: ['Offline', 'Franchise', 'Warehouse']"
)

# 4. Update row actions to have two download buttons
old_actions = """                    // View Detail
                    _ActionIconButton(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View Details',
                      color: AppColors.primary,
                      onTap: () => _showOrderDetail(order),
                    ),
                    const SizedBox(width: 8),
                    // Download Invoice
                    _ActionIconButton(
                      icon: Icons.download_outlined,
                      tooltip: 'Download Invoice',
                      color: AppColors.secondary,
                      onTap: () => _showDownloadDialog(order),
                    ),
                    const SizedBox(width: 8),
                    // Quick Status Update dropdown
                    _buildStatusDropdown(order),"""

new_actions = """                    // View Detail
                    _ActionIconButton(
                      icon: Icons.visibility_outlined,
                      tooltip: 'View Details',
                      color: AppColors.primary,
                      onTap: () => _showOrderDetail(order),
                    ),
                    const SizedBox(width: 8),
                    // Download Proforma
                    _ActionIconButton(
                      icon: Icons.description_outlined,
                      tooltip: 'Download Proforma Invoice',
                      color: AppColors.secondary,
                      onTap: () => _showDownloadDialog(order, invoiceType: 'Proforma Invoice'),
                    ),
                    const SizedBox(width: 8),
                    // Download Purchase
                    _ActionIconButton(
                      icon: Icons.receipt_long_outlined,
                      tooltip: 'Download Purchase Invoice',
                      color: Colors.teal,
                      onTap: () => _showDownloadDialog(order, invoiceType: 'Purchase Invoice'),
                    ),
                    const SizedBox(width: 8),
                    // Quick Status Update dropdown
                    _buildStatusDropdown(order),"""
content = content.replace(old_actions, new_actions)


# 5. Modify _showDownloadDialog signature and buttons
old_signature = "Future<void> _showDownloadDialog(Map<String, dynamic> order) async {"
new_signature = "Future<void> _showDownloadDialog(Map<String, dynamic> order, {String invoiceType = 'All'}) async {"
content = content.replace(old_signature, new_signature)

old_dialog_header = "                        'Invoice Details',"
new_dialog_header = "                        invoiceType == 'Proforma Invoice' ? 'Proforma Details' : invoiceType == 'Purchase Invoice' ? 'Purchase Invoice Details' : 'Invoice Details',"
content = content.replace(old_dialog_header, new_dialog_header)


# Now update the buttons at the bottom of the dialog
# In the original file, it looks like:
#                      TextButton(
#                        onPressed: () => Navigator.pop(ctx),
# ...
#                      const SizedBox(width: 12),
#                      ElevatedButton.icon(
#                        onPressed: () {
#                          Navigator.pop(ctx);
#                          _downloadPdf(
#                            order,
#                            title: 'PROFORMA INVOICE',
# ...
#                      const SizedBox(width: 8),
#                      // Existing Download Invoice button
#                      ElevatedButton.icon(
#                        onPressed: () {
#                          Navigator.pop(ctx);
#                          _downloadPdf(
#                            order,
#                            title: 'INVOICE',
# ...

# We will use re.split to replace the button area safely
body_split = content.split("                      TextButton(")
if len(body_split) > 1:
    end_part = body_split[-1] # The actions container part
    # We want to keep everything before "const SizedBox(width: 12),"
    
    # We can replace the buttons area with conditional rendering
    
    # Let's replace the button rendering in the original string using regex:
    import re
    # Match from TextButton end to the end of the Row
    # The actions area looks like:
    # TextButton(...) ...
    # const SizedBox(...)
    # ElevatedButton(...) ...
    # SizedBox(...)
    # ElevatedButton(...) ...
    #   ],
    # ),
    
    # Actually, let's just use Python string find/replace on the exact content.
    pass

with open("fixxev-crm/lib/screens/orders_screen.dart", "w") as f:
    f.write(content)

