import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:proyecte_cinema/les_meves_entrades.dart';

class SeleccioSeients extends StatefulWidget {
  final String screeningId;
  final String roomId;
  const SeleccioSeients({
    super.key,
    required this.screeningId,
    required this.roomId,
  });

  @override
  State<SeleccioSeients> createState() => _SeleccioSeientsState();
}

class _SeleccioSeientsState extends State<SeleccioSeients> {
  bool _isLoading = false;

  final Set<String> _seientsSeleccionats = {};

  void _toggleSeient(String seientId, bool isOcupat) {
    if (isOcupat) return; // Bloqueig: no es pot interactuar amb seients ocupats

    setState(() {
      if (_seientsSeleccionats.contains(seientId)) {
        _seientsSeleccionats.remove(seientId); // Desseleccionar
      } else {
        _seientsSeleccionats.add(seientId); // Seleccionar
      }
    });
  }

  Future<void> _comprarEntrades() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        List<DocumentReference> ticketRefs = [];

        // 1. Fase de LECTURA: Comprovem si algun dels seients ja està comprat
        for (String seient in _seientsSeleccionats) {
          // Creem un ID únic compost per la sessió i el seient
          final ticketId = '${widget.screeningId}_$seient';
          final ref = FirebaseFirestore.instance
              .collection('tickets')
              .doc(ticketId);

          final snapshot = await transaction.get(ref);
          if (snapshot.exists) {
            // Si existeix, cancel·lem tota la transacció immediatament
            throw Exception(
              'El seient $seient acaba de ser ocupat per un altre usuari.',
            );
          }
          ticketRefs.add(ref);
        }

        // 2. Fase d'ESCRIPTURA: Si arribem aquí, TOTS els seients estan lliures
        int index = 0;
        for (String seient in _seientsSeleccionats) {
          transaction.set(ticketRefs[index], {
            'screeningId': widget.screeningId,
            'seat': seient,
            'userId': userId,
            'purchaseDate': DateTime.now()
                .toIso8601String(), // Format ISO per la data
          });
          index++;
        }
      });

      // 3. ÈXIT: Confirmem la compra i naveguem a les entrades
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Compra realitzada amb èxit!'),
            backgroundColor: Colors.green,
          ),
        );
        // Fem servir pushReplacement per no poder tornar enrere a la selecció de seients
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LesMevesEntrades()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
        // Netejem la selecció perquè l'usuari hagi de triar de nou
        setState(() => _seientsSeleccionats.clear());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Selecciona els teus seients')),

      // CAPA 1: Lectura estàtica de la Sala
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .get(),
        builder: (context, roomSnapshot) {
          if (roomSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final roomData = roomSnapshot.data!.data() as Map<String, dynamic>;
          final int rows = roomData['rows'] ?? 0;
          final int seatsPerRow = roomData['seatsPerRow'] ?? 0;
          final int totalSeats = rows * seatsPerRow;

          // CAPA 2: Lectura en temps real dels Tiquets
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('tickets')
                .where('screeningId', isEqualTo: widget.screeningId)
                .snapshots(),
            builder: (context, ticketsSnapshot) {
              if (ticketsSnapshot.hasError)
                return const Center(child: Text('Error'));

              // Construïm una llista de Strings exclusivament amb els IDs dels seients ocupats
              final seientsOcupats =
                  ticketsSnapshot.data?.docs.map((doc) {
                    return (doc.data() as Map<String, dynamic>)['seat']
                        as String;
                  }).toList() ??
                  [];

              return Column(
                children: [
                  // Dibuix representatiu de la pantalla
                  Container(
                    margin: const EdgeInsets.all(20),
                    height: 40,
                    width: double.infinity,
                    color: Colors.grey[800],
                    alignment: Alignment.center,
                    child: const Text(
                      'P A N T A L L A',
                      style: TextStyle(color: Colors.white, letterSpacing: 8),
                    ),
                  ),

                  // Graella de botons
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            seatsPerRow, // Quants elements hi ha per fila
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: totalSeats,
                      itemBuilder: (context, index) {
                        // Lògica de generació de l'ID del seient (Ex: "C4")
                        final rowIndex = index ~/ seatsPerRow;
                        final colIndex = (index % seatsPerRow) + 1;
                        final seientId =
                            '${String.fromCharCode(65 + rowIndex)}$colIndex';

                        // Avaluació d'estat
                        final isOcupat = seientsOcupats.contains(seientId);
                        final isSeleccionat = _seientsSeleccionats.contains(
                          seientId,
                        );

                        // Assignació de colors
                        Color colorSeient = Colors.green; // Lliure per defecte
                        if (isOcupat) colorSeient = Colors.grey;
                        if (isSeleccionat) colorSeient = Colors.blue;

                        return GestureDetector(
                          onTap: () => _toggleSeient(seientId, isOcupat),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colorSeient,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              seientId,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Barra inferior amb resum i acció de continuar
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.grey, width: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Seleccionats: ${_seientsSeleccionats.length}',
                          style: const TextStyle(fontSize: 16),
                        ),
                        ElevatedButton(
                          onPressed:
                              (_seientsSeleccionats.isEmpty || _isLoading)
                              ? null
                              : _comprarEntrades,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Confirmar Compra'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
