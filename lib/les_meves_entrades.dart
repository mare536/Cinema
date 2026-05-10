import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LesMevesEntrades extends StatelessWidget {
  const LesMevesEntrades({super.key});

  @override
  Widget build(BuildContext context) {
    // Obtenim l'ID de l'usuari actual
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Les Meves Entrades')),
      body: userId == null 
        ? const Center(child: Text('Usuari no autenticat'))
        : StreamBuilder<QuerySnapshot>(
            // FILTRE CRÍTIC: Només descarreguem els tiquets d'aquest usuari
            stream: FirebaseFirestore.instance
                .collection('tickets')
                .where('userId', isEqualTo: userId)
                .orderBy('purchaseDate', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final tickets = snapshot.data?.docs ?? [];

              if (tickets.isEmpty) {
                return const Center(child: Text('Encara no has comprat cap entrada.'));
              }

              return ListView.builder(
                itemCount: tickets.length,
                itemBuilder: (context, index) {
                  final ticket = tickets[index].data() as Map<String, dynamic>;
                  
                  // Convertim la data ISO a un format llegible
                  final String rawDate = ticket['purchaseDate'] ?? '';
                  final purchaseDate = rawDate.split('T')[0];

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      leading: const Icon(Icons.movie_creation, size: 40, color: Colors.blue),
                      title: Text('Sessió ID: ${ticket['screeningId']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Data de compra: $purchaseDate'),
                      // Mostrem el seient destacat
                      trailing: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ticket['seat'] ?? '-',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
    );
  }
}