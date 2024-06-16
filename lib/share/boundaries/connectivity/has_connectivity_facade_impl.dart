import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:tractian_challenger_mobile/share/boundaries/connectivity/has_connectivity_facade.dart';
import 'package:tractian_challenger_mobile/share/boundaries/connectivity/exception/unavailable_network_exception.dart';

class HasConnectivityFacadeImpl implements HasConnectivityFacade {
  final Connectivity connectivity;

  HasConnectivityFacadeImpl(this.connectivity);

  @override
  Future<bool> call() async {
    var result = await (connectivity.checkConnectivity());
    switch (result) {
      case ConnectivityResult.wifi:
      case ConnectivityResult.ethernet:
      case ConnectivityResult.mobile:
        return true;
      default:
        throw UnavailableNetworkException('');
    }
  }
}
