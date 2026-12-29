import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../core/app_config.dart';
import '../core/local_progress_store.dart';
import '../core/mascot_catalog.dart';
import '../core/mascot_selection.dart';
import '../widgets/mascot_3d_preview.dart';
import '../core/theme.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key, required this.store});

  final LocalProgressStore store;

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  String? _playerId;
  String? _busyProductId;
  int _coinsBalance = 0;
  List<Map<String, dynamic>> _products = [];
  Set<String> _owned = {};
  Map<String, dynamic> _activeCosmetics = {};
  String? _activeAvatar;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!AppConfig.supabaseConfigured) {
        throw StateError('المتجر غير متاح حالياً. تحقق من اتصال الإنترنت وحاول مرة أخرى.');
      }
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) throw StateError('سجّل الدخول أولاً لعرض المتجر وحفظ مشترياتك.');
      final playerId = await widget.store.activePlayerId();
      if (playerId == null || playerId.isEmpty) {
        throw StateError('اختر ملف لاعب من صفحة الحساب أولاً.');
      }
      final result = await _api.getCosmeticStore(accessToken: token, playerId: playerId);
      final rawProducts = result['products'];
      final selectedAvatar = result['activeCosmeticKey']?.toString();
      if (selectedAvatar != null && selectedAvatar.trim().isNotEmpty) {
        await MascotSelectionController.instance.setActiveMascot(selectedAvatar);
      }
      if (!mounted) return;
      setState(() {
        _playerId = playerId;
        _products = rawProducts is List
            ? rawProducts.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList()
            : [];
        _owned = (result['ownedProductIds'] as List? ?? const []).map((id) => id.toString()).toSet();
        _activeCosmetics = result['activeCosmetics'] is Map
            ? Map<String, dynamic>.from(result['activeCosmetics'] as Map)
            : {};
        _activeAvatar = result['activeCosmeticKey']?.toString();
        _coinsBalance = (result['coinsBalance'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _friendlyError(error);
      });
    }
  }

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('insufficient_coins')) return 'رصيد العملات غير كافٍ.';
    if (raw.contains('product_not_available')) return 'هذا العنصر لم يعد متاحاً.';
    if (raw.contains('cosmetic_not_owned')) return 'يجب امتلاك العنصر قبل تجهيزه.';
    if (raw.contains('player_not_owned')) return 'ملف اللاعب غير مرتبط بالحساب الحالي.';
    if (raw.startsWith('Bad state: ')) return raw.substring('Bad state: '.length);
    return 'تعذر إكمال العملية. تحقق من اتصال الإنترنت ثم أعد المحاولة.';
  }

  Future<void> _mutate(Map<String, dynamic> product, {required bool equip}) async {
    final id = product['id']?.toString();
    final playerId = _playerId;
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (id == null || playerId == null || token == null) return;
    setState(() => _busyProductId = id);
    try {
      if (equip) {
        await _api.equipCosmetic(accessToken: token, playerId: playerId, productId: id);
      } else {
        final cost = ((product['grants'] as Map?)?['coins_cost'] as num?)?.toInt() ?? 0;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('تأكيد الشراء'),
            content: Text('هل تريد شراء ${product['title_ar'] ?? 'هذا العنصر'} مقابل $cost عملة؟'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('شراء')),
            ],
          ),
        );
        if (confirmed != true) return;
        await _api.purchaseCosmetic(accessToken: token, playerId: playerId, productId: id);
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(equip ? 'تم تجهيز العنصر.' : 'تم شراء العنصر وإضافته إلى مجموعتك.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(error))));
    } finally {
      if (mounted) setState(() => _busyProductId = null);
    }
  }

  String? _mascotAssetForCosmetic(String? key) => AbqariMascotCatalog.assetForCosmetic(key);

  Future<void> _previewProduct(Map<String, dynamic> product) async {
    final grants = product['grants'] is Map
        ? Map<String, dynamic>.from(product['grants'] as Map)
        : <String, dynamic>{};
    final cosmeticKey = grants['cosmetic_key']?.toString();
    final asset = _mascotAssetForCosmetic(cosmeticKey);
    final model = AbqariMascotCatalog.modelForCosmetic(cosmeticKey);
    final emoji = grants['emoji']?.toString() ?? '🌊';
    final imageUrl = grants['image_url']?.toString();
    final hasRemoteImage = imageUrl != null && imageUrl.startsWith('https://');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(product['title_ar']?.toString() ?? 'معاينة العنصر'),
        content: SizedBox(
          width: 260,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 208,
                height: 208,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AbqariColors.sky,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AbqariColors.turquoise.withValues(alpha: 0.35)),
                ),
                alignment: Alignment.center,
                child: hasRemoteImage
                    ? Image.network(
                        imageUrl!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 82)),
                      )
                    : model != null
                    ? Mascot3DPreview(
                        modelAsset: model,
                        alt: product['title_ar']?.toString() ?? 'شخصية من مغامرة المحيط',
                        posterAsset: asset,
                        backgroundColor: AbqariColors.sky,
                      )
                    : asset == null
                        ? Text(emoji, style: const TextStyle(fontSize: 82))
                        : Image.asset(
                            asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 82)),
                          ),
              ),
              if ((product['description_ar']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(product['description_ar'].toString(), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 8),
              Text(
                '${((grants['coins_cost'] as num?)?.toInt() ?? 0)} عملة',
                style: const TextStyle(color: AbqariColors.turquoise, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text('صورة معاينة للعنصر', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  bool _isEquipped(Map<String, dynamic> product) {
    final grants = product['grants'] is Map ? Map<String, dynamic>.from(product['grants'] as Map) : <String, dynamic>{};
    final slot = grants['slot_key']?.toString() ?? 'avatar';
    final key = grants['cosmetic_key']?.toString();
    if (key == null) return false;
    return _activeCosmetics[slot]?.toString() == key || (slot == 'avatar' && _activeAvatar == key);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المتجر والشخصيات'),
        actions: [IconButton(onPressed: _load, tooltip: 'تحديث', icon: const Icon(Icons.refresh_rounded))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.storefront_rounded, size: 48, color: AbqariColors.turquoise),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
                    ]),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: dark ? AbqariColors.navy : AbqariColors.sky,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(children: [
                            const Icon(Icons.savings_rounded, size: 32),
                            const SizedBox(width: 12),
                            Expanded(child: Text('رصيدك الحالي', style: Theme.of(context).textTheme.titleMedium)),
                            Text('$_coinsBalance 🪙', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('الشخصيات والإكسسوارات', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      ..._products.map(_productCard),
                      const SizedBox(height: 20),
                      Text('تُحفظ الملكية والتجهيز على حساب اللاعب، ويعتمد خصم العملات على الخادم لمنع تكرار الشراء.',
                          textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
    );
  }

  Widget _productCard(Map<String, dynamic> product) {
    final grants = product['grants'] is Map ? Map<String, dynamic>.from(product['grants'] as Map) : <String, dynamic>{};
    final id = product['id']?.toString() ?? '';
    final owned = _owned.contains(id);
    final equipped = _isEquipped(product);
    final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
    final emoji = grants['emoji']?.toString() ?? '🌊';
    final imageUrl = grants['image_url']?.toString();
    final hasRemoteImage = imageUrl != null && imageUrl.startsWith('https://');
    final busy = _busyProductId == id;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AbqariColors.sky,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AbqariColors.turquoise.withValues(alpha: 0.32)),
            ),
            child: Semantics(
              button: true,
              label: 'معاينة ${product['title_ar'] ?? 'العنصر'}',
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _previewProduct(product),
                child: Center(
                  child: hasRemoteImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            imageUrl!,
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 30)),
                          ),
                        )
                      : _mascotAssetForCosmetic(grants['cosmetic_key']?.toString()) == null
                      ? Text(emoji, style: const TextStyle(fontSize: 30))
                      : Padding(
                          padding: const EdgeInsets.all(2),
                          child: Image.asset(
                            _mascotAssetForCosmetic(grants['cosmetic_key']?.toString())!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 30)),
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product['title_ar']?.toString() ?? 'عنصر تجميلي', style: const TextStyle(fontWeight: FontWeight.w900)),
            if ((product['description_ar']?.toString() ?? '').isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 3), child: Text(product['description_ar'].toString(), style: Theme.of(context).textTheme.bodySmall)),
            Padding(padding: const EdgeInsets.only(top: 5), child: Text(owned ? (equipped ? 'مجهز حالياً' : 'مملوك') : '$cost عملة', style: const TextStyle(color: AbqariColors.turquoise, fontWeight: FontWeight.w800))),
          ])),
          const SizedBox(width: 8),
          if (equipped)
            const Icon(Icons.check_circle_rounded, color: Colors.green)
          else if (owned)
            OutlinedButton(
              onPressed: busy ? null : () => _mutate(product, equip: true),
              child: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تجهيز'),
            )
          else
            FilledButton(
              onPressed: busy || cost > _coinsBalance ? null : () => _mutate(product, equip: false),
              child: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('شراء'),
            ),
        ]),
      ),
    );
  }
}
