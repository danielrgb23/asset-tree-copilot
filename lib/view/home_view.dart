import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:tractian_challenger_mobile/core/controllers/get_company_controller.dart';
import 'package:tractian_challenger_mobile/view/assets_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  static const routeName = '/home_page';

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final getCompanyController = GetIt.I<GetCompanyController>();

  late Future _future;

  @override
  void initState() {
    super.initState();
    _future = loadData();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
          appBar: AppBar(
            title: Image.asset('assets/images/logo_tractian.png'),
          ),
          body: buildBody(context)),
    );
  }

  buildBody(BuildContext context) {
    return FutureBuilder(
        future: _future,
        builder: ((context, snapshot) {
          switch (snapshot.connectionState) {
            case ConnectionState.waiting:
              return const Center(
                child: CircularProgressIndicator(
                  color: Color.fromRGBO(33, 136, 255, 1),
                ),
              );
            case ConnectionState.none:
              return const Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    Icon(
                      Icons.wifi_off_outlined,
                      size: 50,
                    ),
                    Text(
                        'Ocorreu um erro ao buscar dados.\nVerifique sua conexão com a\nInternet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: Color.fromRGBO(23, 25, 45, 1)))
                  ]));
            case ConnectionState.active:
            case ConnectionState.done:
              if (snapshot.hasError) {
                return const Center(
                    heightFactor: 5,
                    child: Text("Erro ao carregar Dados",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        )));
              }
              return ListView.builder(
                  shrinkWrap: true,
                  itemCount: getCompanyController.items.length,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
                  itemBuilder: ((context, index) {
                    return Padding(
                        padding: EdgeInsets.only(top: index != 0 ? 40 : 0),
                        child: InkWell(
                            // onTap: () => Navigator.of(context)
                            //     .push(
                            //       MaterialPageRoute(
                            //         builder: (context) => AssetsView(
                            //           companyId:
                            //               scheduleGetController.items[index].id,
                            //         ),
                            //       ),
                            //     )
                            //     .then((_) => scheduleGetController.call()),
                            child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                  horizontal: 32,
                                ),
                                // height: 76,
                                decoration: BoxDecoration(
                                  color: const Color.fromRGBO(33, 136, 255, 1),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Row(children: [
                                  Image.asset('assets/images/company_icon.png'),
                                  const SizedBox(width: 16),
                                  Text(getCompanyController.items[index].name,
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white))
                                ]))));
                  }));
          }
        }));
  }

  Future<void> loadData() async {
    await getCompanyController.call();
  }
}
