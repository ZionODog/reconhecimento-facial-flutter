import 'package:flutter/material.dart';

import '../core/tema.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'register_screen.dart';
import 'recognition_screen.dart';
import 'manage_users_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. FUNDO TECH
        Container(decoration: fundo),

        // 2. CONTEÚDO
        Scaffold(
          backgroundColor: Colors.transparent, // Importante
          appBar: AppBar(
            title: const Text(
              "Painel Face Access",
              style: TextStyle(color: corClara),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: corClara),
            actions: [
              IconButton(
                icon: const Icon(Icons.exit_to_app, color: corErro),
                onPressed: () => FirebaseAuth.instance.signOut(),
                tooltip: "Sair",
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Bem-vindo ao Sistema",
                    style: TextStyle(
                      color: corClara,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Selecione uma operação",
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 50),

                  // BOTÃO PRINCIPAL: RECONHECIMENTO
                  _buildMenuButton(
                    context: context,
                    label: "INICIAR RECONHECIMENTO",
                    icon: Icons.face_retouching_natural,
                    color: corDestaque,
                    isPrimary: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RecognitionScreen(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 20),
                  Text(
                    "Área Administrativa",
                    style: TextStyle(color: corClara.withOpacity(0.5)),
                  ),
                  const SizedBox(height: 20),

                  // BOTÕES SECUNDÁRIOS
                  _buildMenuButton(
                    context: context,
                    label: "Cadastrar Novo Usuário",
                    icon: Icons.person_add,
                    color: Colors.white,
                    isPrimary: false,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  _buildMenuButton(
                    context: context,
                    label: "Gerenciar Usuários",
                    icon: Icons.manage_accounts,
                    color: Colors.white,
                    isPrimary: false,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ManageUsersScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Widget auxiliar para criar botões bonitos
  Widget _buildMenuButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required bool isPrimary,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        icon: Icon(icon, color: isPrimary ? corClara : color, size: 28),
        label: Text(
          label,
          style: TextStyle(
            color: isPrimary ? corClara : color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? color : Colors.white.withOpacity(0.1),
          foregroundColor: color,
          elevation: isPrimary ? 5 : 0,
          side: isPrimary
              ? BorderSide.none
              : BorderSide(color: color.withOpacity(0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onTap,
      ),
    );
  }
}
