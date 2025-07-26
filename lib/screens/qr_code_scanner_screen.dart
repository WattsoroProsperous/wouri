import 'package:cash_management_app/screens/cash_transaction_dialogue.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_barcode_scanner/flutter_barcode_scanner.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  _QRScannerScreenState createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  // Avec flutter_barcode_scanner, nous n'avons plus besoin de GlobalKey ou de QRViewController
  // QRViewController? controller; // Suppression de ce contrôleur
  bool _isFlashOn = false; // Le flash sera géré par le scanner modal
  bool _isProcessing = false;

  // La méthode reassemble n'est plus pertinente car le scanner est modal
  // @override
  // void reassemble() {
  //   super.reassemble();
  //   if (controller != null) {
  //     if (Theme.of(context).platform == TargetPlatform.android) {
  //       controller!.pauseCamera();
  //     }
  //     controller!.resumeCamera();
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    // Le scanAreaSize n'est plus utilisé pour un overlay personnalisé avec flutter_barcode_scanner
    // final scanAreaSize = isTablet ? 280.0 : size.width * 0.7;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          'Scanner QR Code',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: isTablet ? 20 : 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                // Un simple conteneur pour le fond, car le scanner est modal
                color: Colors.black,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Bouton pour lancer le scan
                      _buildScanButton(isTablet: isTablet),
                      SizedBox(height: AppTheme.spacingLg),
                      Text(
                        'Appuyez pour scanner un QR Code',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: isTablet ? 16 : 14,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Zone de contrôles moderne
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppTheme.spacingLg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.radius2xl),
                  topRight: Radius.circular(AppTheme.radius2xl),
                ),
                boxShadow: AppTheme.shadowXl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textTertiary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(height: AppTheme.spacingLg),

                  // Avec flutter_barcode_scanner, le flash et la fermeture
                  // sont gérés par le scanner lui-même.
                  // Nous pouvons garder le bouton de fermeture ici pour revenir
                  // à l'écran précédent, mais pas pour fermer le scanner lui-même.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Le bouton flash ne contrôlera plus directement le flash,
                      // car c'est le scanner modal qui le gère.
                      // Vous pouvez le supprimer ou l'adapter pour autre chose.
                      // Pour cet exemple, je le supprime pour éviter la confusion.
                      // _buildControlButton(
                      //   icon: _isFlashOn ? Icons.flash_off_rounded : Icons.flash_on_rounded,
                      //   label: _isFlashOn ? 'Flash Off' : 'Flash On',
                      //   color: _isFlashOn ? AppColors.warning : AppColors.amber,
                      //   onPressed: _toggleFlash, // Cette fonction ne sera plus pertinente de la même manière
                      //   isTablet: isTablet,
                      // ),
                      _buildControlButton(
                        icon: Icons.close_rounded,
                        label: 'Fermer Écran', // Changer le libellé pour clarifier
                        color: AppColors.textSecondary,
                        onPressed: () => Navigator.pop(context),
                        isTablet: isTablet,
                      ),
                    ],
                  ),

                  SizedBox(height: AppTheme.spacingMd),

                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppColors.amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: AppColors.amber, size: isTablet ? 20 : 18),
                        SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: Text(
                            'Appuyez sur "Scanner le QR Code" pour lancer le scan.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: isTablet ? 14 : 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Nouveau bouton pour lancer le scan
  Widget _buildScanButton({required bool isTablet}) {
    return Container(
      width: isTablet ? 180 : 150,
      height: isTablet ? 180 : 150,
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(isTablet ? 90 : 75),
        border: Border.all(color: AppColors.primary, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(isTablet ? 90 : 75),
          onTap: _scanQRCode, // Appel de la fonction de scan
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.primary,
                size: isTablet ? 70 : 60,
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Scanner',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: isTablet ? 18 : 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // La méthode _onQRViewCreated n'est plus nécessaire
  // void _onQRViewCreated(QRViewController controller) {
  //   this.controller = controller;
  //   controller.scannedDataStream.listen((scanData) {
  //     if (scanData.code != null && !_isProcessing) {
  //       _processQRCode(scanData.code!);
  //     }
  //   });
  // }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    required bool isTablet,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isTablet ? 60 : 56,
          height: isTablet ? 60 : 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.2), color.withOpacity(0.1)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: color.withOpacity(0.3), width: 2),
            boxShadow: AppTheme.shadowSm,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              child: Icon(icon, color: color, size: isTablet ? 28 : 24),
            ),
          ),
        ),
        SizedBox(height: AppTheme.spacingXs),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: isTablet ? 12 : 10,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // La méthode _toggleFlash n'est plus pertinente ici
  // Elle est gérée par le scan modal de flutter_barcode_scanner
  // void _toggleFlash() async {
  //   try {
  //     if (controller != null) {
  //       await controller!.toggleFlash();
  //       setState(() {
  //         _isFlashOn = !_isFlashOn;
  //       });
  //     } else {
  //       _showErrorSnackBar('Caméra non initialisée');
  //     }
  //   } catch (e) {
  //     _showErrorSnackBar('Flash non disponible');
  //   }
  // }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          margin: EdgeInsets.all(AppTheme.spacingMd),
        ),
      );
    }
  }

  // Nouvelle méthode pour lancer le scan avec flutter_barcode_scanner
  Future<void> _scanQRCode() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    String barcodeScanRes;
    try {
      barcodeScanRes = await FlutterBarcodeScanner.scanBarcode(
        "#ff6666", // Couleur de la ligne de scan (format #RRGGBB)
        "Annuler", // Texte du bouton d'annulation
        true,       // Activer/désactiver le bouton de flash (peut ne pas fonctionner sur toutes les plateformes/web)
        ScanMode.QR, // Spécifier que nous voulons scanner un QR Code
      );
    } on Exception catch (e) {
      barcodeScanRes = 'Failed to get barcode: $e';
      _showErrorSnackBar('Erreur lors du scan : $e');
    }

    if (!mounted) return;

    if (barcodeScanRes != '-1' && barcodeScanRes != 'Failed to get barcode: PlatformException(FORMAT_NOTE_SUPPORTED, Not supported, null, null)' && barcodeScanRes != 'Failed to get barcode: PlatformException(MISSING_PERMISSIONS, Camera permission not granted, null, null)') {
      // Le scan a réussi et l'utilisateur n'a pas annulé
      _processQRCode(barcodeScanRes);
    } else if (barcodeScanRes == '-1') {
      // L'utilisateur a annulé le scan
      _showErrorSnackBar('Scan annulé.');
      setState(() {
        _isProcessing = false;
      });
    } else {
      // Gérer d'autres erreurs spécifiques si nécessaire
      _showErrorSnackBar('Erreur de scan: $barcodeScanRes');
      setState(() {
        _isProcessing = false;
      });
    }
  }


  void _processQRCode(String qrData) async {
    // Si l'on était dans un état de traitement (après avoir appelé le scanner)
    // on revient à false après avoir traité ou annulé.
    // Pas besoin de controller?.pauseCamera() ou _resumeScanning() ici car le scanner est modal
    // et se ferme de lui-même.

    List<String> parts = qrData.split(':');
    if (parts.length >= 4) {
      String action = parts[0];
      String type = parts[1];
      String userAccount = parts[2];
      String amount = parts[3];

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => CashTransactionDialog(
          action: action,
          userAccount: userAccount,
          amount: amount,
          onComplete: () {
            Navigator.pop(context); // Ferme le dialogue
            Navigator.pop(context); // Retourne à l'écran précédent
            setState(() { _isProcessing = false; }); // Réinitialise l'état
          },
          onCancel: () {
            Navigator.pop(context); // Ferme le dialogue
            setState(() { _isProcessing = false; }); // Réinitialise l'état
          },
        ),
      );
    } else {
      _showErrorSnackBar('QR Code invalide: $qrData');
      setState(() {
        _isProcessing = false; // Réinitialise l'état même en cas d'erreur de format
      });
    }
  }

  // Les méthodes _resumeScanning et dispose du controller ne sont plus nécessaires
  // car le scanner est modal et n'a pas de contrôleur persistant de vue.
  // @override
  // void dispose() {
  //   controller?.dispose();
  //   super.dispose();
  // }
}