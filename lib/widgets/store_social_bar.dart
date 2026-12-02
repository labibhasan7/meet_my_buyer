import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/api/api_client.dart';
import 'package:meet_my_app_buyer/screens/chat_screen.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Follow / Connect / Message for a store, with its follower and connection
/// counts. Talks to /social/... directly.
class StoreSocialBar extends StatefulWidget {
  final String sellerId;
  const StoreSocialBar({super.key, required this.sellerId});

  @override
  State<StoreSocialBar> createState() => _StoreSocialBarState();
}

class _StoreSocialBarState extends State<StoreSocialBar> {
  final _api = ApiClient();

  int _followers = 0;
  int _connections = 0;
  bool _following = false;

  /// null, or {'id', 'status': connected | requested | incoming}.
  Map<String, dynamic>? _connection;
  bool _loaded = false;
  bool _busy = false;

  String get _sid => widget.sellerId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = Map<String, dynamic>.from(await _api.get('/social/stores/$_sid') as Map);
      if (!mounted) return;
      setState(() {
        _followers = (j['followers'] as num?)?.toInt() ?? 0;
        _connections = (j['connections'] as num?)?.toInt() ?? 0;
        _following = j['is_following'] == true;
        _connection = j['connection'] is Map ? Map<String, dynamic>.from(j['connection'] as Map) : null;
        _loaded = true;
      });
    } catch (_) {
      // Feature not available yet on the server: show Message only.
    }
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggleFollow() async {
    if (_busy) return;
    final was = _following;
    setState(() {
      _busy = true;
      _following = !was;
      _followers += was ? -1 : 1;
    });
    try {
      was ? await _api.delete('/social/stores/$_sid/follow') : await _api.post('/social/stores/$_sid/follow');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _following = was;
        _followers += was ? 1 : -1;
      });
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connect() async {
    if (_busy) return;
    final c = _connection;
    final status = c?['status'] as String?;
    if (status == 'connected' || status == 'requested') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(status == 'connected' ? 'Remove connection?' : 'Cancel request?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      if (c == null || status == 'incoming') {
        final res = Map<String, dynamic>.from(await _api.post('/social/connections', {'user_id': _sid}) as Map);
        if (!mounted) return;
        setState(() => _connection = res);
        _snack(res['status'] == 'connected' ? 'Connected' : 'Connection request sent');
      } else {
        await _api.delete('/social/connections/${c['id']}');
        if (!mounted) return;
        setState(() => _connection = null);
      }
      _load();
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _connection?['status'] as String?;
    final connectLabel = switch (status) {
      'connected' => 'Connected',
      'requested' => 'Requested',
      'incoming' => 'Accept',
      _ => 'Connect',
    };
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_loaded) ...[
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF5F6368)),
              children: [
                TextSpan(text: '$_followers', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                TextSpan(text: _followers == 1 ? ' follower' : ' followers'),
                const TextSpan(text: '  ·  '),
                TextSpan(text: '$_connections', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                TextSpan(text: _connections == 1 ? ' connection' : ' connections'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _toggleFollow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _following ? Colors.white : AppTheme.brand,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 0,
                      side: _following ? const BorderSide(color: AppTheme.hairline) : null,
                      shape: shape,
                    ),
                    child: Text(_following ? 'Following' : 'Follow', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _connect,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      backgroundColor: status == 'incoming' ? AppTheme.brand : Colors.white,
                      side: const BorderSide(color: AppTheme.hairline),
                      shape: shape,
                    ),
                    child: Text(connectLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: () => openChatWithStore(context, sellerId: _sid),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Message', style: TextStyle(fontWeight: FontWeight.w800)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              side: const BorderSide(color: AppTheme.hairline),
              shape: shape,
            ),
          ),
        ),
      ],
    );
  }
}
