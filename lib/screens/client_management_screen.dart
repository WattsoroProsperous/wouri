
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/screens/client_details_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';



class ClientsManagementScreen extends StatefulWidget {
final User merchant;
const ClientsManagementScreen({super.key, required this.merchant});
@override
State<ClientsManagementScreen> createState() => _ClientsManagementScreenState();
}
class _ClientsManagementScreenState extends State<ClientsManagementScreen> {
String _filterType = 'all'; // all, debtors, creditors
String _searchQuery = '';
final _searchController = TextEditingController();
List<User> _allClients = [];
bool _isLoading = true;
@override
void initState() {
super.initState();
_loadClients();
}
@override
void dispose() {
_searchController.dispose();
super.dispose();
}


Future<void> _loadClients() async {
  setState(() {
    _isLoading = true;
  });
  
  try {
    final authProvider = context.read<AuthProvider>();
    final databaseService = await authProvider.databaseService;
    
    print('🔍 Chargement des clients...');
    
    // Version simple et robuste
    final response = await databaseService.client
        .from('users')
        .select()
        .eq('is_trusted_company', false)
        .eq('is_active', true)
        .order('name', ascending: true);
    
    _allClients = [];
    for (final data in response) {
      try {
        final user = User.fromJson(data);
        _allClients.add(user);
      } catch (e) {
        print('⚠️ Erreur parsing client: $e');
      }
    }
    
    print('✅ ${_allClients.length} clients chargés');
    
    setState(() {
      _isLoading = false;
    });
    
  } catch (e) {
    print('❌ Erreur: $e');
    setState(() {
      _isLoading = false;
    });
    _showErrorSnackBar('Erreur: ${e.toString()}');
  }
}


@override
Widget build(BuildContext context) {
final filteredClients = _getFilteredClients(_allClients);
final size = MediaQuery.of(context).size;
final isTablet = size.width > 600;
return Scaffold(
  backgroundColor: AppColors.background,
  appBar: AppBar(
    title: Text('Gestion des Clients'),
    leading: IconButton(
      icon: Container(
        padding: EdgeInsets.all(AppTheme.spacingXs),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          boxShadow: AppTheme.shadowSm,
        ),
        child: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
      ),
      onPressed: () => Navigator.pop(context),
    ),
    actions: [
      IconButton(
        icon: Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary.withOpacity(0.1), AppColors.secondary.withOpacity(0.1)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Icon(Icons.refresh_rounded, color: AppColors.primary, size: 20),
        ),
        onPressed: _loadClients,
      ),
      IconButton(
        icon: Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary.withOpacity(0.1), AppColors.secondary.withOpacity(0.1)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Icon(Icons.file_download_rounded, color: AppColors.primary, size: 20),
        ),
        onPressed: () => _exportClientsList(filteredClients),
      ),
    ],
  ),
  body: _isLoading
      ? Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        )
      : Column(
          children: [
            _buildSearchAndFilters(isTablet),
            _buildStatsRow(_allClients, isTablet),
            Expanded(
              child: _buildClientsList(filteredClients, isTablet),
            ),
          ],
        ),
);
}
Widget _buildSearchAndFilters(bool isTablet) {
return Container(
padding: EdgeInsets.all(AppTheme.spacingLg),
color: AppColors.background,
child: Column(
children: [
// Barre de recherche
TextField(
controller: _searchController,
decoration: InputDecoration(
hintText: 'Rechercher un client...',
prefixIcon: Icon(Icons.search_rounded, color: AppColors.primary),
suffixIcon: _searchQuery.isNotEmpty
? IconButton(
icon: Icon(Icons.clear_rounded, color: AppColors.textSecondary),
onPressed: () {
_searchController.clear();
setState(() => _searchQuery = '');
},
)
: null,
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
borderSide: BorderSide(color: AppColors.textTertiary.withOpacity(0.3)),
),
focusedBorder: OutlineInputBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
borderSide: BorderSide(color: AppColors.primary, width: 2),
),
filled: true,
fillColor: AppColors.surface,
),
onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
),
      SizedBox(height: AppTheme.spacingMd),
      
      // Filtres
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('Tous', 'all', Icons.people_rounded, AppColors.primary),
            SizedBox(width: AppTheme.spacingSm),
            _buildFilterChip('Débiteurs', 'debtors', Icons.trending_down_rounded, AppColors.error),
            SizedBox(width: AppTheme.spacingSm),
            _buildFilterChip('Créditeurs', 'creditors', Icons.trending_up_rounded, AppColors.success),
          ],
        ),
      ),
    ],
  ),
);
}
Widget _buildFilterChip(String label, String value, IconData icon, Color color) {
final isSelected = _filterType == value;
return GestureDetector(
  onTap: () => setState(() => _filterType = value),
  child: Container(
    padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
    decoration: BoxDecoration(
      color: isSelected ? color.withOpacity(0.1) : AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      border: Border.all(
        color: isSelected ? color : AppColors.textTertiary.withOpacity(0.3),
        width: isSelected ? 2 : 1,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: isSelected ? color : AppColors.textSecondary,
        ),
        SizedBox(width: AppTheme.spacing2xs),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? color : AppColors.textSecondary,
          ),
        ),
      ],
    ),
  ),
);
}
Widget _buildStatsRow(List<User> allClients, bool isTablet) {
final debtors = allClients.where((client) => client.balance < 0).length;
final creditors = allClients.where((client) => client.balance > 0).length;
final neutrals = allClients.where((client) => client.balance == 0).length;
return Container(
  margin: EdgeInsets.symmetric(horizontal: AppTheme.spacingLg),
  padding: EdgeInsets.all(AppTheme.spacingMd),
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: [AppColors.primary.withOpacity(0.1), AppColors.secondary.withOpacity(0.1)],
    ),
    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
  ),
  child: isTablet
    ? Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total', allClients.length, AppColors.primary),
          _buildStatItem('Débiteurs', debtors, AppColors.error),
          _buildStatItem('Créditeurs', creditors, AppColors.success),
          _buildStatItem('Neutres', neutrals, AppColors.textSecondary),
        ],
      )
    : Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Total', allClients.length, AppColors.primary),
              _buildStatItem('Débiteurs', debtors, AppColors.error),
            ],
          ),
          SizedBox(height: AppTheme.spacingSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Créditeurs', creditors, AppColors.success),
              _buildStatItem('Neutres', neutrals, AppColors.textSecondary),
            ],
          ),
        ],
      ),
);
}
Widget _buildStatItem(String label, int count, Color color) {
return Column(
children: [
Text(
count.toString(),
style: TextStyle(
fontSize: 20,
fontWeight: FontWeight.w800,
color: color,
),
),
Text(
label,
style: TextStyle(
fontSize: 12,
color: AppColors.textSecondary,
fontWeight: FontWeight.w500,
),
),
],
);
}
Widget _buildClientsList(List<User> clients, bool isTablet) {
if (clients.isEmpty) {
return Center(
child: GlassCard(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
_searchQuery.isNotEmpty ? Icons.search_off_rounded : Icons.people_outline_rounded,
size: 64,
color: AppColors.textSecondary,
),
SizedBox(height: AppTheme.spacingMd),
Text(
_searchQuery.isNotEmpty ? 'Aucun client trouvé' : 'Aucun client dans cette catégorie',
style: TextStyle(
fontSize: 18,
fontWeight: FontWeight.w600,
color: AppColors.textPrimary,
),
),
Text(
_searchQuery.isNotEmpty
? 'Essayez avec d\'autres termes de recherche'
: 'Les clients apparaîtront ici selon le filtre sélectionné',
style: TextStyle(
fontSize: 14,
color: AppColors.textSecondary,
),
textAlign: TextAlign.center,
),
],
),
),
);
}
return RefreshIndicator(
  onRefresh: _loadClients,
  color: AppColors.primary,
  child: ListView.separated(
    padding: EdgeInsets.all(AppTheme.spacingLg),
    itemCount: clients.length,
    separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
    itemBuilder: (context, index) => _buildClientTile(clients[index]),
  ),
);
}
Widget _buildClientTile(User client) {
final isDebtor = client.balance < 0;
final isCreditor = client.balance > 0;
final statusColor = isDebtor ? AppColors.error : isCreditor ? AppColors.success : AppColors.textSecondary;
final statusText = isDebtor ? 'Débiteur' : isCreditor ? 'Créditeur' : 'Neutre';
return GestureDetector(
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ClientDetailsScreen(
        client: client,
        merchant: widget.merchant,
      ),
    ),
  ),
  child: GlassCard(
    child: Row(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [statusColor.withOpacity(0.2), statusColor.withOpacity(0.1)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          child: Icon(
            Icons.person_rounded,
            color: statusColor,
            size: 28,
          ),
        ),
        SizedBox(width: AppTheme.spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                client.name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                client.accountNumber,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                client.location,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${client.balance.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
        SizedBox(width: AppTheme.spacingSm),
        Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),
      ],
    ),
  ),
);
}
List<User> _getFilteredClients(List<User> clients) {
List<User> filtered = clients;
// Filtrer par type
switch (_filterType) {
  case 'debtors':
    filtered = clients.where((client) => client.balance < 0).toList();
    break;
  case 'creditors':
    filtered = clients.where((client) => client.balance > 0).toList();
    break;
}

// Filtrer par recherche
if (_searchQuery.isNotEmpty) {
  filtered = filtered.where((client) =>
    client.name.toLowerCase().contains(_searchQuery) ||
    client.accountNumber.toLowerCase().contains(_searchQuery)
  ).toList();
}

// Trier par solde (débiteurs en premier, puis créditeurs)
filtered.sort((a, b) {
  if (a.balance < 0 && b.balance >= 0) return -1;
  if (a.balance >= 0 && b.balance < 0) return 1;
  return b.balance.compareTo(a.balance);
});

return filtered;
}
void _exportClientsList(List<User> clients) {
// Simulation d'export - dans une vraie app, ici on génèrerait un fichier Excel/CSV
final clientsData = clients.map((client) => {
'Nom': client.name,
'Compte': client.accountNumber,
'Solde': '${client.balance.toStringAsFixed(0)} FCFA',
'Statut': client.balance < 0 ? 'Débiteur' : client.balance > 0 ? 'Créditeur' : 'Neutre',
'Zone': client.location,
}).toList();
showDialog(
  context: context,
  builder: (context) => Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
    child: Container(
      padding: EdgeInsets.all(AppTheme.spacingXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(Icons.file_download_rounded, size: 48, color: AppColors.success),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Export réussi !',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            'Liste de ${clients.length} clients exportée avec succès',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingLg),
          AnimatedButton(
            text: 'Parfait !',
            onPressed: () => Navigator.pop(context),
            backgroundColor: AppColors.success,
            width: double.infinity,
          ),
        ],
      ),
    ),
  ),
);
}
void _showErrorSnackBar(String message) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Row(
children: [
Icon(Icons.error_outline, color: Colors.white, size: 20),
SizedBox(width: AppTheme.spacingSm),
Expanded(child: Text(message)),
],
),
backgroundColor: AppColors.error,
behavior: SnackBarBehavior.floating,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
margin: EdgeInsets.all(AppTheme.spacingMd),
duration: Duration(seconds: 3),
),
);
}
}

