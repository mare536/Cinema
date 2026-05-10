import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:proyecte_cinema/seleccio_seients.dart';

class DetallPelicula extends StatelessWidget {
  final String movieId;
  final String titulo;

  const DetallPelicula({
    super.key,
    required this.movieId,
    required this.titulo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Sessions disponibles: ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('screenings')
                  .where('movieId', isEqualTo: movieId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Center(child: Text('Error carregant sessions'));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final sessions = snapshot.data?.docs ?? [];

                if (sessions.isEmpty) {
                  return const Center(
                    child: Text('Nohi ha sessions programades'),
                  );
                }

                return ListView.builder(
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final sessio =
                        sessions[index].data() as Map<String, dynamic>;

                    final String fechaRaw = sessio['startTime'] ?? '';
                    final String hora = fechaRaw.contains('T')
                        ? fechaRaw.split('T')[1]
                        : fechaRaw;
                    final dia = fechaRaw.contains('T')
                        ? fechaRaw.split('T')[0]
                        : '';

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.access_time),
                        title: Text('Dia: $dia - Hora: $hora'),
                        subtitle: Text('Preu: ${sessio['price']} €'),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SeleccioSeients(
                                screeningId: sessions[index].id,
                                roomId: sessio['roomId'],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
