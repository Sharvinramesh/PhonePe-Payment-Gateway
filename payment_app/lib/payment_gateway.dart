
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:phonepe_payment_sdk/phonepe_payment_sdk.dart';

class PaymentGateway extends StatefulWidget {
  const PaymentGateway({super.key});

  @override
  State<PaymentGateway> createState() => _PaymentGatewayState();
}

class _PaymentGatewayState extends State<PaymentGateway> {
  // Test credentials
  final String environment = "SANDBOX";  // Must be exactly "SANDBOX" or "PRODUCTION"
  final String merchantId = "PGTESTPAYUAT";  // Test merchant ID
  final bool enableLogging = true;
  
  // Salt key for checksum (not needed for init, but for transaction)
  final String saltKey = "099eb0cd-02cf-4e2a-8aca-3e6c6aff0399";
  final String saltIndex = "1";
  
  final String endPoint = "/pg/v1/pay";
  final String callbackUrl =
      "https://webook.site/77e26269-ec6c-4ca4-b0c5-689e32ff085c";

  String result = "";
  bool _isInitialized = false;


String generateTxnId() {
  final random = Random();
  return "TXN_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(999999)}";
}

  @override
  void initState() {
    super.initState();
    initPhonePe();
  }

  void initPhonePe() async {
    try {
      String flowId = "FLOW${DateTime.now().millisecondsSinceEpoch}";
      flowId = flowId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
      
      // print("Initializing SDK with:");
      // print("Environment: $environment");
      // print("Merchant ID: $merchantId");
      // print("Flow ID: $flowId");
      // print("Enable Logging: $enableLogging");

      // Initialize the SDK
      bool isInitialized = await PhonePePaymentSdk.init(
        environment,    
        merchantId,     
        flowId,         
        enableLogging,  
      );

      // print("SDK Initialization Result: $isInitialized");
      
      setState(() {
        _isInitialized = isInitialized;
        result = "SDK Initialized: $isInitialized";
      });

      // If initialization is successful, you can now make transactions
      if (isInitialized) {
        print("SDK initialized successfully!");
      } else {
        print("SDK initialization failed!");
      }
      
    } catch (error) {
      print("SDK Init Error: $error");
      setState(() {
        result = "SDK Init Error: $error";
      });
    }
  }

  void startTransaction() async {
    // Check if SDK is initialized first
    if (!_isInitialized) {
      setState(() {
        result = "SDK not initialized yet. Please wait...";
      });
      return;
    }

    try {
      // Generate unique transaction ID
     final transactionId = generateTxnId();
      
      final requestData = {
        "merchantId": merchantId,
        "merchantTransactionId": transactionId,
        "merchantUserId": "MUID${DateTime.now().millisecondsSinceEpoch}",
        "amount": 10000,
        "mobileNumber": "9999999999",
        "callbackUrl": callbackUrl,
        "paymentInstrument": {
          "type": "UPI_INTENT"
        },
      };

      String jsonRequest = jsonEncode(requestData);
      String base64Body = base64.encode(utf8.encode(jsonRequest));
      
      // Generate checksum: base64Body + endPoint + saltKey
      String checksumString = base64Body + endPoint + saltKey;
      String sha256Checksum = sha256.convert(utf8.encode(checksumString)).toString();
      String finalChecksum = "$sha256Checksum###$saltIndex";
      
      // print("Transaction ID: $transactionId");
      // print("Base64 Body: $base64Body");
      // print("Checksum: $finalChecksum");

      // Prepare request for PhonePe SDK
      String request = jsonEncode({"request": base64Body});

      // Start transaction
      final response = await PhonePePaymentSdk.startTransaction(
        request,
        finalChecksum,
      );

      if (response != null) {
        print("Response: $response");
        String status = response['status'].toString();
        String error = response['error']?.toString() ?? "";

        setState(() {
          if (status == "SUCCESS") {
            result = "Payment Success ✅";
          } else {
            result = "Payment Failed ❌\nStatus: $status\nError: $error";
          }
        });
      } else {
        setState(() {
          result = "Transaction Cancelled";
        });
      }
    } catch (error) {
      print("Transaction Error: $error");
      setState(() {
        result = "Transaction Error: $error";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("PhonePe Payment Test"), centerTitle: true),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: startTransaction,
                child: const Text("Pay Now (Test Mode)"),
              ),
              const SizedBox(height: 20),
              Text(result, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              Text(
                _isInitialized ? "SDK Status: ✅ Initialized" : "SDK Status: ⏳ Initializing...",
                style: TextStyle(
                  color: _isInitialized ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Make sure PhonePe Test App is installed:\ncom.phonepe.simulator",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
