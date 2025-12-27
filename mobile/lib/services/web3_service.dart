import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart'; // Client from http package
import '../utils/constants.dart';

class Web3Service {
  // GANACHE RPC URL (127.0.0.1 for Windows/Local)
  static const String rpcUrl = 'http://127.0.0.1:7545';
  
  late Web3Client _client;
  Credentials? _credentials;

  Credentials? get credentials => _credentials;

  Future<void> setCredentials(String privateKey) async {
    _credentials = EthPrivateKey.fromHex(privateKey);
  }

  Future<String?> getOwnAddress() async {
    if (_credentials == null) return null;
    return (await _credentials!.extractAddress()).hex;
  }

  /// Helper to derive address from a given private key string
  String getAddressFromPrivateKey(String privateKey) {
    try {
      final credentials = EthPrivateKey.fromHex(privateKey);
      return credentials.address.hex;
    } catch (e) {
      return "";
    }
  }

  late DeployedContract _contract;
  late ContractFunction _recordCountFunction;
  late ContractFunction _getRecordFunction;

  Web3Service() {
    _client = Web3Client(rpcUrl, Client());
    _initContract();
  }

  void _initContract() {
    _contract = DeployedContract(
      ContractAbi.fromJson(AppConstants.contractAbi, 'HealthRecord'),
      EthereumAddress.fromHex(AppConstants.contractAddress),
    );

    _recordCountFunction = _contract.function('getRecordCount');
    _getRecordFunction = _contract.function('getRecord');
  }

  Future<String> getNetworkId() async {
    final id = await _client.getNetworkId();
    return id.toString();
  }

  Future<int> getRecordCount(String patientAddress) async {
    final sender = await _credentials?.extractAddress();
    final result = await _client.call(
      sender: sender,
      contract: _contract,
      function: _recordCountFunction,
      params: [EthereumAddress.fromHex(patientAddress)],
    );
    return result.first.toInt();
  }

  Future<List<dynamic>> getRecord(String patientAddress, int index) async {
    final sender = await _credentials?.extractAddress();
    final result = await _client.call(
      sender: sender,
      contract: _contract,
      function: _getRecordFunction,
      params: [EthereumAddress.fromHex(patientAddress), BigInt.from(index)],
    );
    return result;
  }

  Future<String> addRecord(String patientAddress, String title, String dataHash) async {
    if (_credentials == null) throw Exception("Credentials not set");
    
    final addFunction = _contract.function('addRecord');
    final result = await _client.sendTransaction(
      _credentials!,
      Transaction.callContract(
        contract: _contract,
        function: addFunction,
        parameters: [EthereumAddress.fromHex(patientAddress), title, dataHash],
      ),
      chainId: 1337, // Correct EVM Chain ID
      fetchChainIdFromNetworkId: false,
    );
    return result;
  }

  Future<String> authorizeDoctor(String doctorAddress) async {
    if (_credentials == null) throw Exception("Credentials not set");
    
    final function = _contract.function('authorizeDoctor');
    final result = await _client.sendTransaction(
      _credentials!,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [EthereumAddress.fromHex(doctorAddress)],
      ),
      chainId: 1337, // Correct EVM Chain ID
      fetchChainIdFromNetworkId: false,
    );
    return result;
  }

  Future<String> revokeDoctor(String doctorAddress) async {
    if (_credentials == null) throw Exception("Credentials not set");
    
    final function = _contract.function('revokeDoctor');
    final result = await _client.sendTransaction(
      _credentials!,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [EthereumAddress.fromHex(doctorAddress)],
      ),
      chainId: 1337, // Correct EVM Chain ID
      fetchChainIdFromNetworkId: false,
    );
    return result;
  }

  Future<String> deleteRecord(String patientAddress, int index) async {
    if (_credentials == null) throw Exception("Credentials not set");
    
    final function = _contract.function('deleteRecord');
    final result = await _client.sendTransaction(
      _credentials!,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [EthereumAddress.fromHex(patientAddress), BigInt.from(index)],
      ),
      chainId: 1337,
      fetchChainIdFromNetworkId: false,
    );
    return result;
  }

  Future<List<String>> getAuthorizedDoctors(String patientAddress) async {
    // This is a view function, so no transaction needed
    final function = _contract.function('getAuthorizedDoctors');
    final result = await _client.call(
      contract: _contract,
      function: function,
      params: [EthereumAddress.fromHex(patientAddress)],
    );
    
    // Result is List<dynamic> containing List<EthereumAddress>
    final List<dynamic> addresses = result.first;
    return addresses.map((e) => e.toString()).toList();
  }

  Future<List<String>> getDoctorPatients(String doctorAddress) async {
    final function = _contract.function('getDoctorPatients');
    final result = await _client.call(
      contract: _contract,
      function: function,
      params: [EthereumAddress.fromHex(doctorAddress)],
    );
    
    final List<dynamic> addresses = result.first;
    return addresses.map((e) => e.toString()).toList();
  }
}
