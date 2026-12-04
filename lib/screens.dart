// lib/screens.dart
import 'package:flutter/material.dart';
import 'poker_engine.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1F17),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.casino, size: 80, color: Color(0xFFD4AF37)),
            const SizedBox(height: 16),
            const Text(
              'TEXAS HOLD\'EM\nDEALER TABLE',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 48),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SetupScreen()),
                );
              },
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Créer nouvelle partie'),
            ),
          ],
        ),
      ),
    );
  }
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int _playerCount = 4;
  final TextEditingController _sbController = TextEditingController(text: '10');
  final TextEditingController _bbController = TextEditingController(text: '20');
  final List<TextEditingController> _nameControllers = [];
  final List<TextEditingController> _stackControllers = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 10; i++) {
      _nameControllers.add(TextEditingController(text: 'Joueur ${i + 1}'));
      _stackControllers.add(TextEditingController(text: '1000'));
    }
  }

  void _startGame() {
    int sb = int.tryParse(_sbController.text) ?? 10;
    int bb = int.tryParse(_bbController.text) ?? 20;

    List<Player> players = [];
    for (int i = 0; i < _playerCount; i++) {
      String name = _nameControllers[i].text.trim().isEmpty
          ? 'Joueur ${i + 1}'
          : _nameControllers[i].text.trim();
      int stack = int.tryParse(_stackControllers[i].text) ?? 1000;
      players.add(Player(id: 'p_$i', name: name, stack: stack));
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TableScreen(
          engine: PokerEngine(players: players, smallBlind: sb, bigBlind: bb),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuration de la table')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sbController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Small Blind', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _bbController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Big Blind', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Nombre de joueurs : $_playerCount', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    IconButton(
                      onPressed: _playerCount > 2 ? () => setState(() => _playerCount--) : null,
                      icon: const Icon(Icons.remove_circle),
                    ),
                    IconButton(
                      onPressed: _playerCount < 10 ? () => setState(() => _playerCount++) : null,
                      icon: const Icon(Icons.add_circle),
                    ),
                  ],
                )
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _playerCount,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      CircleAvatar(child: Text('${index + 1}')),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _nameControllers[index],
                          decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _stackControllers[index],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Jetons', border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _startGame,
                child: const Text('COMMENCER LE BET', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TableScreen extends StatefulWidget {
  final PokerEngine engine;
  const TableScreen({super.key, required this.engine});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  double _raiseSliderValue = 0;

  @override
  void initState() {
    super.initState();
    _resetSlider();
  }

  void _resetSlider() {
    if (widget.engine.street != BettingStreet.showdown) {
      _raiseSliderValue = widget.engine.minRaiseTotal.toDouble();
    }
  }

  void _performAction(VoidCallback action) {
    setState(() {
      action();
      _resetSlider();
    });

    if (widget.engine.street == BettingStreet.showdown) {
      _showShowdownDialog();
    }
  }

  Future<void> _showShowdownDialog() async {
    final pots = widget.engine.calculatePots();

    for (int i = 0; i < pots.length; i++) {
      final pot = pots[i];
      final eligiblePlayers = widget.engine.players
          .where((p) => pot.eligiblePlayerIds.contains(p.id))
          .toList();

      if (eligiblePlayers.length == 1) {
        widget.engine.awardPot(pot, [eligiblePlayers.first.id]);
        continue;
      }

      Set<String> selectedWinners = {eligiblePlayers.first.id};

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              return AlertDialog(
                title: Text(i == 0 ? 'Main Pot : ${pot.amount}' : 'Side Pot $i : ${pot.amount}'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Sélectionnez le(s) gagnant(s) :'),
                    ...eligiblePlayers.map((p) {
                      return CheckboxListTile(
                        title: Text(p.name),
                        value: selectedWinners.contains(p.id),
                        onChanged: (val) {
                          setDialogState(() {
                            if (val == true) {
                              selectedWinners.add(p.id);
                            } else if (selectedWinners.length > 1) {
                              selectedWinners.remove(p.id);
                            }
                          });
                        },
                      );
                    }),
                  ],
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () {
                      widget.engine.awardPot(pot, selectedWinners.toList());
                      Navigator.pop(ctx);
                    },
                    child: const Text('Distribuer le pot'),
                  ),
                ],
              );
            },
          );
        },
      );
    }

    setState(() {
      widget.engine.startNewHand();
      _resetSlider();
    });
  }

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
final activePlayer = engine.currentPlayer;
final pots = engine.calculatePots();
double minRaise = engine.minRaiseTotal.toDouble();
double maxRaise = (activePlayer.currentBet + activePlayer.stack).toDouble();
if (_raiseSliderValue < minRaise) _raiseSliderValue = minRaise;
if (_raiseSliderValue > maxRaise) _raiseSliderValue = maxRaise;
return Scaffold(
backgroundColor: const Color(0xFF0D1F17),
appBar: AppBar(
backgroundColor: Colors.black54,
title: Text('Tour : ${engine.street.name.toUpperCase()}'),
actions: [
IconButton(
icon: const Icon(Icons.undo),
tooltip: 'Annuler la dernière action',
onPressed: engine.canUndo ? () => _performAction(engine.undo) : null,
),
],
),
body: Column(
children: [
Container(
width: double.infinity,
padding: const EdgeInsets.all(16),
color: Colors.black38,
child: Column(
children: [
Text(
'POT TOTAL : ${engine.totalPot}',
style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
),
if (pots.length > 1)
Wrap(
spacing: 8,
children: List.generate(pots.length, (i) {
return Chip(
label: Text(i == 0 ? 'Main: ${pots[i].amount}' : 'Side $i: ${pots[i].amount}'),
);
}),
),
],
),
),
Expanded(
child: ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: engine.players.length,
itemBuilder: (context, index) {
final p = engine.players[index];
final isTurn = index == engine.currentPlayerIndex && engine.street != BettingStreet.showdown;
final isDealer = index == engine.dealerIndex;
return Card(
color: isTurn
? Colors.amber.shade900
: (p.status == PlayerStatus.folded || p.status == PlayerStatus.eliminated)
? Colors.white10
: Colors.white12,
child: ListTile(
leading: CircleAvatar(
backgroundColor: isDealer ? const Color(0xFFD4AF37) : Colors.grey,
foregroundColor: isDealer ? Colors.black : Colors.white,
child: Text(isDealer ? 'D' : '${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
),
title: Text(
p.name,
style: TextStyle(
color: Colors.white,
fontWeight: isTurn ? FontWeight.bold : FontWeight.normal,
decoration: p.status == PlayerStatus.folded ? TextDecoration.lineThrough : null,
),
),
subtitle: Text(
'Tapis : ${p.stack}  |  Statut : ${p.status.name}',
style: const TextStyle(color: Colors.white70),
),
trailing: p.currentBet > 0
? Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
decoration: BoxDecoration(
color: Colors.green,
borderRadius: BorderRadius.circular(12),
),
child: Text(
'Mise: ${p.currentBet}',
style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
),
)
: null,
),
);
},
),
),
if (engine.street != BettingStreet.showdown)
Container(
padding: const EdgeInsets.all(16),
decoration: const BoxDecoration(
color: Color(0xFF162B21),
borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Text(
'À parler : ${activePlayer.name} (Tapis: ${activePlayer.stack})',
style: const TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
),
if (engine.canRaise && maxRaise > minRaise) ...[
Row(
children: [
Text('${minRaise.toInt()}', style: const TextStyle(color: Colors.white70)),
Expanded(
child: Slider(
value: _raiseSliderValue,
min: minRaise,
max: maxRaise,
divisions: ((maxRaise - minRaise) / (engine.smallBlind > 0 ? engine.smallBlind : 1)).clamp(1, 100).toInt(),
label: _raiseSliderValue.toInt().toString(),
onChanged: (val) => setState(() => _raiseSliderValue = val),
),
),
Text('${maxRaise.toInt()}', style: const TextStyle(color: Colors.white70)),
],
),
],
const SizedBox(height: 8),
Row(
children: [
Expanded(
child: ElevatedButton(
style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
onPressed: () => _performAction(engine.fold),
child: const Text('FOLD'),
),
),
const SizedBox(width: 8),
Expanded(
child: ElevatedButton(
style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
onPressed: () => _performAction(engine.checkOrCall),
child: Text(engine.callAmount == 0 ? 'CHECK' : 'CALL ${engine.callAmount}'),
),
),
const SizedBox(width: 8),
Expanded(
child: ElevatedButton(
style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
onPressed: engine.canRaise
? () => _performAction(() => engine.betOrRaise(_raiseSliderValue.toInt()))
: null,
child: Text(
_raiseSliderValue.toInt() >= maxRaise
? 'ALL-IN'
: (engine.currentHighestBet == 0 ? 'BET ${_raiseSliderValue.toInt()}' : 'RAISE ${_raiseSliderValue.toInt()}'),
),
),
),
],
),
],
),
),
],
),
);
}
}