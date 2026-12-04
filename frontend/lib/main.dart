import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'screens/login_screen.dart';
import 'theme.dart';
void main(){WidgetsFlutterBinding.ensureInitialized();runApp(KikosApp(api:ApiClient()));}
class KikosApp extends StatelessWidget{const KikosApp({super.key,required this.api});final ApiClient api;@override Widget build(BuildContext context)=>MaterialApp(title:"Kiko's",debugShowCheckedModeBanner:false,theme:kikosTheme(),home:LoginScreen(api:api),routes:{'/login':(_)=>LoginScreen(api:api)});}
