// lib/poker_engine.dart
import 'dart:math';

enum PlayerStatus { active, folded, allIn, eliminated }
enum BettingStreet { preFlop, flop, turn, river, showdown }

class Player {
  final String id;
  String name;
  int stack;
  int currentBet;
  int totalHandBet;
  PlayerStatus status;

  Player({
    required this.id,
    required this.name,
    required this.stack,
    this.currentBet = 0,
    this.totalHandBet = 0,
    this.status = PlayerStatus.active,
  });

  Player copy() => Player(
        id: id,
        name: name,
        stack: stack,
        currentBet: currentBet,
        totalHandBet: totalHandBet,
        status: status,
      );
}

class SidePot {
  int amount;
  List<String> eligiblePlayerIds;
  SidePot({required this.amount, required this.eligiblePlayerIds});
}

class GameSnapshot {
  final List<Player> players;
  final int dealerIndex;
  final int currentPlayerIndex;
  final BettingStreet street;
  final int currentHighestBet;
  final int minRaiseDelta;
  final int lastFullRaiseBet;
  final List<String> actedPlayerIds;

  GameSnapshot({
    required this.players,
    required this.dealerIndex,
    required this.currentPlayerIndex,
    required this.street,
    required this.currentHighestBet,
    required this.minRaiseDelta,
    required this.lastFullRaiseBet,
    required this.actedPlayerIds,
  });
}

class PokerEngine {
  List<Player> players;
  final int smallBlind;
  final int bigBlind;

  int dealerIndex = 0;
  int currentPlayerIndex = 0;
  BettingStreet street = BettingStreet.preFlop;

  int currentHighestBet = 0;
  int minRaiseDelta = 0;
  int lastFullRaiseBet = 0;
  Set<String> actedPlayerIds = {};

  final List<GameSnapshot> _history = [];

  PokerEngine({
    required this.players,
    required this.smallBlind,
    required this.bigBlind,
  }) {
    startNewHand(firstHand: true);
  }

  void _saveSnapshot() {
    _history.add(GameSnapshot(
      players: players.map((p) => p.copy()).toList(),
      dealerIndex: dealerIndex,
      currentPlayerIndex: currentPlayerIndex,
      street: street,
      currentHighestBet: currentHighestBet,
      minRaiseDelta: minRaiseDelta,
      lastFullRaiseBet: lastFullRaiseBet,
      actedPlayerIds: List.from(actedPlayerIds),
    ));
  }

  bool get canUndo => _history.isNotEmpty;

  void undo() {
    if (_history.isEmpty) return;
    final snap = _history.removeLast();
    players = snap.players;
    dealerIndex = snap.dealerIndex;
    currentPlayerIndex = snap.currentPlayerIndex;
    street = snap.street;
    currentHighestBet = snap.currentHighestBet;
    minRaiseDelta = snap.minRaiseDelta;
    lastFullRaiseBet = snap.lastFullRaiseBet;
    actedPlayerIds = snap.actedPlayerIds.toSet();
  }

  int _nextActiveIndex(int fromIndex) {
    int count = players.length;
    for (int i = 1; i <= count; i++) {
      int idx = (fromIndex + i) % count;
      if (players[idx].status == PlayerStatus.active) {
        return idx;
      }
    }
    return -1;
  }

  int _nextNonEliminatedIndex(int fromIndex) {
    int count = players.length;
    for (int i = 1; i <= count; i++) {
      int idx = (fromIndex + i) % count;
      if (players[idx].status != PlayerStatus.eliminated) {
        return idx;
      }
    }
    return -1;
  }

  void startNewHand({bool firstHand = false}) {
    _history.clear();
    for (var p in players) {
      p.currentBet = 0;
      p.totalHandBet = 0;
      p.status = p.stack > 0 ? PlayerStatus.active : PlayerStatus.eliminated;
    }

    final aliveCount = players.where((p) => p.status == PlayerStatus.active).length;
    if (aliveCount < 2) return;

    if (!firstHand) {
      dealerIndex = _nextNonEliminatedIndex(dealerIndex);
    } else {
      if (players[dealerIndex].status == PlayerStatus.eliminated) {
        dealerIndex = _nextNonEliminatedIndex(dealerIndex);
      }
    }

    street = BettingStreet.preFlop;
    actedPlayerIds.clear();

    int sbIndex = (aliveCount == 2) ? dealerIndex : _nextActiveIndex(dealerIndex);
    int bbIndex = _nextActiveIndex(sbIndex);

    _postBlind(players[sbIndex], smallBlind);
    _postBlind(players[bbIndex], bigBlind);

    currentHighestBet = bigBlind;
    minRaiseDelta = bigBlind;
    lastFullRaiseBet = bigBlind;

    currentPlayerIndex = _nextActiveIndex(bbIndex);
    if (currentPlayerIndex == -1) {
      _advanceStreet();
    }
  }

  void _postBlind(Player player, int amount) {
    int actual = min(amount, player.stack);
    player.stack -= actual;
    player.currentBet += actual;
    player.totalHandBet += actual;
    if (player.stack == 0) {
      player.status = PlayerStatus.allIn;
    }
  }

  Player get currentPlayer => players[currentPlayerIndex];

  int get callAmount {
    int diff = currentHighestBet - currentPlayer.currentBet;
    return min(max(0, diff), currentPlayer.stack);
  }

  int get minRaiseTotal {
    int target = currentHighestBet + minRaiseDelta;
    return min(target, currentPlayer.currentBet + currentPlayer.stack);
  }

  bool get canRaise {
    bool hasAlreadyActedOnFullBet = actedPlayerIds.contains(currentPlayer.id) &&
        currentPlayer.currentBet >= lastFullRaiseBet;
    if (hasAlreadyActedOnFullBet) return false;
    return (currentPlayer.currentBet + currentPlayer.stack) > currentHighestBet;
  }

  void fold() {
    _saveSnapshot();
    currentPlayer.status = PlayerStatus.folded;
    actedPlayerIds.add(currentPlayer.id);
    _nextTurn();
  }

  void checkOrCall() {
    _saveSnapshot();
    int toPay = callAmount;
    currentPlayer.stack -= toPay;
    currentPlayer.currentBet += toPay;
    currentPlayer.totalHandBet += toPay;
    if (currentPlayer.stack == 0) {
      currentPlayer.status = PlayerStatus.allIn;
    }
    actedPlayerIds.add(currentPlayer.id);
    _nextTurn();
  }

  void betOrRaise(int totalBetOnStreet) {
    _saveSnapshot();
    int maxPossible = currentPlayer.currentBet + currentPlayer.stack;
    int finalBet = min(totalBetOnStreet, maxPossible);
    int addedChips = finalBet - currentPlayer.currentBet;

    currentPlayer.stack -= addedChips;
    currentPlayer.currentBet = finalBet;
    currentPlayer.totalHandBet += addedChips;

    if (currentPlayer.stack == 0) {
      currentPlayer.status = PlayerStatus.allIn;
    }

    int raiseIncrement = finalBet - currentHighestBet;
    if (raiseIncrement > 0) {
      currentHighestBet = finalBet;
      if (raiseIncrement >= minRaiseDelta) {
        minRaiseDelta = raiseIncrement;
        lastFullRaiseBet = finalBet;
        actedPlayerIds.clear();
      }
    }

    actedPlayerIds.add(currentPlayer.id);
    _nextTurn();
  }

  void _nextTurn() {
    final inHand = players.where((p) => p.status == PlayerStatus.active || p.status == PlayerStatus.allIn).toList();
    if (inHand.length <= 1) {
      street = BettingStreet.showdown;
      return;
    }

    final activePlayers = players.where((p) => p.status == PlayerStatus.active).toList();
    bool allMatched = activePlayers.every((p) => p.currentBet == currentHighestBet && actedPlayerIds.contains(p.id));

    if (activePlayers.isEmpty || (activePlayers.length == 1 && allMatched) || allMatched) {
      _advanceStreet();
      return;
    }

    int nextIdx = _nextActiveIndex(currentPlayerIndex);
    if (nextIdx == -1) {
      _advanceStreet();
    } else {
      currentPlayerIndex = nextIdx;
    }
  }

  void _advanceStreet() {
    for (var p in players) {
      p.currentBet = 0;
    }
    currentHighestBet = 0;
    minRaiseDelta = bigBlind;
    lastFullRaiseBet = 0;
    actedPlayerIds.clear();

    final activePlayers = players.where((p) => p.status == PlayerStatus.active).toList();
    if (activePlayers.length <= 1 || street == BettingStreet.river) {
      street = BettingStreet.showdown;
      return;
    }

    switch (street) {
      case BettingStreet.preFlop:
        street = BettingStreet.flop;
        break;
      case BettingStreet.flop:
        street = BettingStreet.turn;
        break;
      case BettingStreet.turn:
        street = BettingStreet.river;
        break;
      default:
        street = BettingStreet.showdown;
        return;
    }

    currentPlayerIndex = _nextActiveIndex(dealerIndex);
  }

  int get totalPot => players.fold(0, (sum, p) => sum + p.totalHandBet);

  List<SidePot> calculatePots() {
    List<Player> contributors = players.where((p) => p.totalHandBet > 0).toList();
    List<int> levels = contributors.map((p) => p.totalHandBet).toSet().toList()..sort();

    List<SidePot> pots = [];
    int previousLevel = 0;

    for (int level in levels) {
      int slice = level - previousLevel;
      if (slice <= 0) continue;

      int potAmount = 0;
      List<String> eligibleIds = [];

      for (var p in contributors) {
        if (p.totalHandBet >= level) {
          potAmount += slice;
          if (p.status != PlayerStatus.folded) {
            eligibleIds.add(p.id);
          }
        }
      }

      if (potAmount > 0 && eligibleIds.isNotEmpty) {
        if (pots.isNotEmpty && _sameIds(pots.last.eligiblePlayerIds, eligibleIds)) {
          pots.last.amount += potAmount;
        } else {
          pots.add(SidePot(amount: potAmount, eligiblePlayerIds: eligibleIds));
        }
      }
      previousLevel = level;
    }
    return pots;
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    return a.toSet().containsAll(b);
  }

  void awardPot(SidePot pot, List<String> winnerIds) {
    if (winnerIds.isEmpty) return;
    int share = pot.amount ~/ winnerIds.length;
    int remainder = pot.amount % winnerIds.length;

    for (String id in winnerIds) {
      players.firstWhere((p) => p.id == id).stack += share;
    }

    if (remainder > 0) {
      for (int i = 1; i <= players.length; i++) {
        int idx = (dealerIndex + i) % players.length;
        if (winnerIds.contains(players[idx].id)) {
          players[idx].stack += remainder;
          break;
        }
      }
    }
  }
}
