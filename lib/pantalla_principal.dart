import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'lista_peliculas.dart';

class PantallaPrincipal extends StatelessWidget {
  const PantallaPrincipal({super.key});

  Future<void> _tancarSessio() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Cartellera"),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(onPressed: _tancarSessio, icon: Icon(Icons.logout)),
        ],
      ),
      body: const ListaPeliculas()
    );
  }
}
