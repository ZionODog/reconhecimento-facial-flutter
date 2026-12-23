import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/vector_store.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<UserModel> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  // 1. Carrega a lista do Firebase
  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      List<UserModel> users = await _firebaseService.fetchAllUsers();
      if (mounted) {
        setState(() {
          _users = users;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Erro ao carregar: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 2. Lógica de Exclusão
  Future<void> _deleteUser(UserModel user) async {
    // A. Confirmação Visual
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey[900],
            title: const Text(
              "Confirmar Exclusão",
              style: TextStyle(color: corClara),
            ),
            content: Text(
              "Tem certeza que deseja remover ${user.name}? Essa ação apagará a foto, os dados e o acesso facial.",
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  "Cancelar",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "EXCLUIR",
                  style: TextStyle(color: corErro, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    setState(() => _isLoading = true);

    try {
      await _firebaseService.deleteUser(user.id, user.photoUrl);

      // Sem o vetor local, a pessoa deixa de ser reconhecida neste aparelho.
      await VectorStore().remover(user.re);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Usuário e Acesso Facial removidos!"),
            backgroundColor: corErro,
          ),
        );
      }

      // D. Recarrega a lista para sumir o nome da tela
      _loadUsers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Erro ao apagar: $e")));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. FUNDO TECH
        Container(decoration: fundo),

        // 2. CONTEÚDO
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              "Gerenciar Usuários",
              style: TextStyle(color: corClara),
            ),
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: corClara),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadUsers, // Botão para recarregar manual
                tooltip: "Atualizar Lista",
              ),
            ],
          ),
          body: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: corDestaque),
                )
              : _users.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(
                        Icons.people_outline,
                        size: 80,
                        color: Colors.white24,
                      ),
                      SizedBox(height: 10),
                      Text(
                        "Nenhum usuário cadastrado.",
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    return Card(
                      color: Colors.black.withOpacity(0.6),
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: BorderSide(color: corClara.withOpacity(0.1)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),
                        leading: CircleAvatar(
                          backgroundColor: corDestaque,
                          radius: 25,
                          // A foto fica criptografada na nuvem, então mostramos a inicial.
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name[0].toUpperCase()
                                : "?",
                            style: const TextStyle(
                              color: corClara,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          user.name,
                          style: const TextStyle(
                            color: corClara,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            "RE: ${user.re}",
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                        trailing: Container(
                          decoration: BoxDecoration(
                            color: corErro.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.delete_forever,
                              color: corErro,
                            ),
                            onPressed: () => _deleteUser(user),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
