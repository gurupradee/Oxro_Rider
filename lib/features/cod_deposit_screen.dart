import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/partner_controller.dart';
import '../ui/oxro_localization.dart';
import '../ui/theme.dart';

class CodDepositScreen extends StatefulWidget {
  const CodDepositScreen({super.key, required this.controller});
  final PartnerController controller;
  @override
  State<CodDepositScreen> createState() => _CodDepositScreenState();
}
class _CodDepositScreenState extends State<CodDepositScreen> with WidgetsBindingObserver {
  final _amount = TextEditingController();
  Razorpay? _checkout;
  bool _busy = false, _ready = false, _open = false, _pending = false;
  int _due = 0;
  String _mode = '', _message = 'Connect OXRO backend and sign in to enable payments.';
  String _last = '';
  bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _valid { final n = int.tryParse(_amount.text); return n != null && n > 0 && n * 100 <= _due; }
  String _money(int p) => '₹${(p / 100).toStringAsFixed(2)}';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_android) {
      _checkout = Razorpay();
      _checkout!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _success);
      _checkout!.on(Razorpay.EVENT_PAYMENT_ERROR, _failed);
      _checkout!.on(Razorpay.EVENT_EXTERNAL_WALLET, _external);
      _refresh();
    } else { _message = 'Use the Android app for Razorpay checkout.'; }
  }
  Future<Map<String,dynamic>> _call(Map<String,dynamic> body) async {
    final client = Supabase.instance.client;
    if (client.auth.currentSession == null) throw StateError('Sign in required');
    final result = await client.functions.invoke('oxro-cod-payment', body: body);
    if (result.status != 200 || result.data is! Map) throw StateError('Backend unavailable');
    return Map<String,dynamic>.from(result.data as Map);
  }
  Future<void> _refresh() async {
    if (!_android || _busy || _open || !mounted) return;
    setState(() { _busy = true; _ready = false; });
    try {
      final data = await _call({'action':'status'});
      if (!mounted) return;
      final due = (data['balance_paise'] as num).toInt();
      final pending = data['pending'] != null;
      final credit = data['last_credit'];
      setState(() {
        _due = due; _pending = pending; _mode = data['mode'] as String;
        _ready = _mode == 'live' || _mode == 'test';
        if (_amount.text.isEmpty || !_valid) _amount.text = '${due ~/ 100}';
        _last = credit is Map ? '${credit['gateway_payment_id']} · ${_money((credit['amount_paise'] as num).toInt())}' : '';
        _message = pending ? 'Payment pending or under review. Do not pay again. Refresh status or contact support.' : 'Balance from the verified server ledger.';
      });
    } catch (_) {
      if (mounted) setState(() { _ready = false; _message = 'Payment unavailable. Sign in to the OXRO backend or refresh status. Do not retry an unverified payment.'; });
    } finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _pay() async {
    if (!_ready || _pending || _busy || _open || !_valid || !_android) return;
    final paise = int.parse(_amount.text) * 100;
    final ok = await showDialog<bool>(context: context,builder:(context)=>AlertDialog(title: const OxroText('Confirm deposit'),content: OxroText('${_money(paise)} · ${_mode == 'live' ? 'Real payment' : 'Test payment'}'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const OxroText('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,true),child:const OxroText('Continue'))]));
    if (!mounted || ok != true || _busy || _pending || _open || !_ready) return;
    setState(() { _busy = true; _ready = false; });
    try {
      final order = await _call({'action':'create','amount_paise':paise});
      if (!mounted) return;
      if (order['amount_paise'] != paise || order['currency'] != 'INR' || order['mode'] != _mode || order['order_id'] is! String || order['key'] is! String) throw StateError('Order mismatch');
      setState(() { _pending = true; _open = true; _message = 'Checkout opened. Waiting for server verification.'; });
      _checkout!.open({'key':order['key'],'order_id':order['order_id'],'amount':paise,'currency':'INR','name':'OXRO','description':'COD deposit','theme':{'color':'#002046'}});
    } catch (_) {
      if (mounted) setState(() { _open = false; _pending = true; _message = 'Checkout unavailable. Refresh status before any further payment.'; });
    } finally { if (mounted) setState(() => _busy = false); }
  }
  void _success(PaymentSuccessResponse r) => _returned();
  void _failed(PaymentFailureResponse r) => _returned();
  void _external(ExternalWalletResponse r) { /* not evidence of payment */ }
  void _returned() {
    if (!mounted) return;
    setState(() { _open = false; _message = 'Checking payment with the server. Do not pay again.'; });
    _refresh();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed && !_open) _refresh(); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); _checkout?.clear(); _amount.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Deposit COD')),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth:580),child: ListView(padding: const EdgeInsets.all(20),children:[
      Container(padding: const EdgeInsets.all(22),decoration: BoxDecoration(color:Oxro.navy,borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const OxroText('Outstanding COD',style:TextStyle(color:Colors.white70,fontWeight:FontWeight.w600)),const SizedBox(height:8),OxroText(_ready?_money(_due):'—',style:const TextStyle(color:Colors.white,fontSize:32,fontWeight:FontWeight.w800)),
        if (_mode.isNotEmpty) OxroText(_mode=='live'?'Live payment':'Test payment',style:const TextStyle(color:Colors.white70))])),
      const SizedBox(height:24),const OxroText('Deposit amount',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:12),
      TextField(controller:_amount,enabled:_ready&&!_pending&&!_busy&&!_open,keyboardType:TextInputType.number,inputFormatters:[FilteringTextInputFormatter.digitsOnly],onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixText:'₹ ',border:OutlineInputBorder())),
      const SizedBox(height:24),const OxroText('Secure checkout',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:8),
      const Card(child:Padding(padding:EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[OxroText('Razorpay · UPI'),SizedBox(height:8),OxroText('Google Pay, PhonePe and Paytm when available in checkout.')]))),
      const SizedBox(height:16),OxroText(_message),if(_last.isNotEmpty)...[const SizedBox(height:8),OxroText('Last verified deposit: $_last')],const SizedBox(height:20),
      FilledButton(onPressed:_ready&&!_pending&&!_busy&&!_open&&_valid?_pay:null,style:FilledButton.styleFrom(backgroundColor:Oxro.navy,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(54)),child:const OxroText('Continue to Razorpay')),
      TextButton(onPressed:_busy||_open||!_android?null:_refresh,child:const OxroText('Refresh payment status')),
      if(_busy)const LinearProgressIndicator(),
    ])))));
}
