import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import 'shared_pref.dart';

void main() {
  runApp(const TetrisApp());
}

class TetrisApp extends StatelessWidget {
  const TetrisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter Tetris',
      theme: ThemeData.dark(useMaterial3: true),
      home: const TetrisPage(),
    );
  }
}

class TetrisPage extends StatefulWidget {
  const TetrisPage({super.key});

  @override
  State<TetrisPage> createState() => _TetrisPageState();
}

class _TetrisPageState extends State<TetrisPage> {
  late final TetrisGame game;
  int highScore = 0;

  @override
  void initState() {
    super.initState();
    game = TetrisGame(
      onTick: () => setState(() {}),
      onScoreChanged: _checkHighScore,
    );
    _loadHighScore();
  }

  Future<void> _loadHighScore() async {
    highScore = await PrefsService.getHighScore();
    setState(() {});
  }

  Future<void> _checkHighScore() async {
    if (game.score > highScore) {
      setState(() => highScore = game.score);
      await PrefsService.saveHighScore(game.score);
    }
  }

  @override
  void dispose() {
    game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = AspectRatio(
      aspectRatio: TetrisGame.cols / TetrisGame.rows,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 20,
                  spreadRadius: 2,
                  color: Colors.black54,
                ),
              ],
            ),
            child: CustomPaint(painter: BoardPainter(game)),
          );
        },
      ),
    );

    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Text(
          'Score: ${game.score}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          'High Score: $highScore',
          style: const TextStyle(fontSize: 18, color: Colors.amber),
        ),
        Text(
          'Lines: ${game.linesCleared}',
          style: const TextStyle(fontSize: 16),
        ),
        Text('Level: ${game.level}', style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        const Text('Next:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SizedBox(
          width: 120,
          height: 120,
          child: CustomPaint(painter: NextPiecePainter(game)),
        ),
        const SizedBox(height: 8),
        if (game.gameOver)
          const Text(
            'Game Over',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );

    final controls = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _roundBtn(icon: Icons.rotate_left, onPressed: game.rotate),
          _roundBtn(icon: Icons.arrow_left, onPressed: game.moveLeft),
          _roundBtn(icon: Icons.arrow_drop_down, onPressed: game.softDrop),
          _roundBtn(icon: Icons.arrow_right, onPressed: game.moveRight),
          _roundBtn(
            icon: Icons.keyboard_double_arrow_down,
            onPressed: game.hardDrop,
          ),
        ],
      ),
    );

    final topBar = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FilledButton.icon(
              onPressed: game.isRunning ? game.pause : game.start,
              icon: Icon(game.isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(
                game.isRunning
                    ? 'Pause'
                    : (game.hasStarted ? 'Resume' : 'Start'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () {
                game.reset();
                setState(() {});
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reset'),
            ),
          ],
        ),

        OutlinedButton.icon(
          onPressed: () async {
            await PrefsService.clearHighScore();
            setState(() => highScore = 0);
          },
          icon: const Icon(Icons.delete_forever),
          label: const Text('Clear High Score'),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Flutter Tetris'), centerTitle: true),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  topBar,
                  const SizedBox(height: 10),
                  Flexible(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(flex: 3, child: board),
                            const SizedBox(width: 16),
                            Flexible(flex: 2, child: panel),
                          ],
                        );
                      },
                    ),
                  ),
                  controls,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundBtn({required IconData icon, required VoidCallback onPressed}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(14),
      ),
      onPressed: onPressed,
      child: Icon(icon, size: 30),
    );
  }
}

// --------------------------- GAME LOGIC ---------------------------

enum Tetromino { I, O, T, S, Z, J, L }

class TetrisGame {
  static const int rows = 20;
  static const int cols = 10;

  final void Function() onTick;
  final void Function()? onScoreChanged;
  Timer? _timer;
  bool isRunning = false;
  bool hasStarted = false;
  bool gameOver = false;

  int score = 0;
  int level = 1;
  int linesCleared = 0;

  late List<List<Color?>> board;

  Tetromino currentType = Tetromino.I;
  List<Point<int>> currentCells = [];
  Point<int> currentPos = const Point(3, 0);
  int rotation = 0;

  List<Point<int>> ghostCells = [];
  final List<Tetromino> _bag = [];
  final Random _rng = Random();

  TetrisGame({required this.onTick, this.onScoreChanged}) {
    reset();
  }

  void reset() {
    _timer?.cancel();
    isRunning = false;
    hasStarted = false;
    gameOver = false;
    score = 0;
    level = 1;
    linesCleared = 0;
    board = List.generate(rows, (_) => List<Color?>.filled(cols, null));
    _bag.clear();
    _refillBag();
    _spawnNewPiece();
    _updateGhost();
    onTick();
  }

  void start() {
    if (gameOver) return;
    isRunning = true;
    hasStarted = true;
    _scheduleTick();
    onTick();
  }

  void pause() {
    isRunning = false;
    _timer?.cancel();
    onTick();
  }

  void dispose() {
    _timer?.cancel();
  }

  void _scheduleTick() {
    _timer?.cancel();
    final interval = _levelToMs(level);
    _timer = Timer.periodic(Duration(milliseconds: interval), (_) {
      if (!isRunning) return;
      _tick();
    });
  }

  int _levelToMs(int lvl) => max(90, 800 - (lvl - 1) * 60);

  void _tick() {
    if (!_moveBy(0, 1)) {
      _lockPiece();
      final cleared = _clearLines();
      if (cleared > 0) {
        linesCleared += cleared;
        if (linesCleared ~/ 10 + 1 > level) {
          level = linesCleared ~/ 10 + 1;
          _scheduleTick();
        }
      }
      if (!_spawnNewPiece()) {
        gameOver = true;
        pause();
      }
    }
    _updateGhost();
    onTick();
  }

  void moveLeft() {
    if (isRunning) {
      _moveBy(-1, 0);
      _updateGhost();
      onTick();
    }
  }

  void moveRight() {
    if (isRunning) {
      _moveBy(1, 0);
      _updateGhost();
      onTick();
    }
  }

  void softDrop() {
    if (!isRunning) return;
    _moveBy(0, 1);
    _updateGhost();
    onTick();
  }

  void hardDrop() {
    if (!isRunning) return;
    while (_moveBy(0, 1)) {}
    _lockPiece();
    final cleared = _clearLines();
    if (cleared > 0) {
      linesCleared += cleared;
    }
    if (!_spawnNewPiece()) {
      gameOver = true;
      pause();
    }
    _updateGhost();
    onTick();
  }

  void rotate() {
    if (!isRunning) return;
    final oldRot = rotation;
    rotation = (rotation + 1) % 4;
    final rotated = _shapeCells(currentType, rotation);

    const kicks = [
      Point(0, 0),
      Point(-1, 0),
      Point(1, 0),
      Point(-2, 0),
      Point(2, 0),
      Point(0, -1),
    ];
    bool placed = false;
    for (final k in kicks) {
      if (_validAt(currentPos + k, rotated)) {
        currentCells = rotated;
        currentPos += k;
        placed = true;
        break;
      }
    }
    if (!placed) rotation = oldRot;
    _updateGhost();
    onTick();
  }

  bool _moveBy(int dx, int dy) {
    final newPos = Point(currentPos.x + dx, currentPos.y + dy);
    if (_validAt(newPos, currentCells)) {
      currentPos = newPos;
      return true;
    }
    return false;
  }

  bool _validAt(Point<int> pos, List<Point<int>> cells) {
    for (final c in cells) {
      final x = pos.x + c.x;
      final y = pos.y + c.y;
      if (x < 0 || x >= cols || y >= rows) return false;
      if (y >= 0 && board[y][x] != null) return false;
    }
    return true;
  }

  void _lockPiece() {
    final color = tetrominoColor[currentType]!;
    bool nearTop = false;

    for (final c in currentCells) {
      final x = currentPos.x + c.x;
      final y = currentPos.y + c.y;

      if (y < 0) continue; // ignore invisible area

      // If piece locks within top 3 rows, mark for game over
      if (y < 3) {
        nearTop = true;
      }

      if (y >= 0 && y < rows && x >= 0 && x < cols) {
        board[y][x] = color;
      }
    }

    // ✅ Give 10 points when block lands
    score += 10;
    onScoreChanged?.call();

    // ✅ Game over if piece lands near top (within top 3 visible rows)
    if (nearTop) {
      gameOver = true;
      pause();
    }
  }

  int _clearLines() {
    int cleared = 0;
    for (int y = rows - 1; y >= 0; y--) {
      if (board[y].every((c) => c != null)) {
        cleared++;
        for (int yy = y; yy > 0; yy--) {
          board[yy] = List<Color?>.from(board[yy - 1]);
        }
        board[0] = List<Color?>.filled(cols, null);
        y++;
      }
    }

    if (cleared > 0) {
      score += cleared * 50;
      onScoreChanged?.call();
    }

    return cleared;
  }

  bool _spawnNewPiece() {
    currentType = _nextFromBag();
    rotation = 0;
    currentCells = _shapeCells(currentType, rotation);
    currentPos = const Point(3, 0);
    if (currentType == Tetromino.I) {
      currentPos = const Point(3, -1);
    }
    return true;
  }

  void _updateGhost() {
    var pos = currentPos;
    while (_validAt(Point(pos.x, pos.y + 1), currentCells)) {
      pos = Point(pos.x, pos.y + 1);
    }
    ghostCells = currentCells
        .map((c) => Point(c.x + pos.x, c.y + pos.y))
        .toList();
  }

  void _refillBag() {
    final all = Tetromino.values.toList()..shuffle(_rng);
    _bag.addAll(all);
  }

  Tetromino _nextFromBag() {
    if (_bag.isEmpty) _refillBag();
    return _bag.removeLast();
  }

  List<Point<int>> _shapeCells(Tetromino t, int rot) {
    List<Point<int>> base;
    switch (t) {
      case Tetromino.I:
        base = [
          const Point(0, 1),
          const Point(1, 1),
          const Point(2, 1),
          const Point(3, 1),
        ];
        break;
      case Tetromino.O:
        base = [
          const Point(1, 0),
          const Point(2, 0),
          const Point(1, 1),
          const Point(2, 1),
        ];
        break;
      case Tetromino.T:
        base = [
          const Point(1, 0),
          const Point(0, 1),
          const Point(1, 1),
          const Point(2, 1),
        ];
        break;
      case Tetromino.S:
        base = [
          const Point(1, 0),
          const Point(2, 0),
          const Point(0, 1),
          const Point(1, 1),
        ];
        break;
      case Tetromino.Z:
        base = [
          const Point(0, 0),
          const Point(1, 0),
          const Point(1, 1),
          const Point(2, 1),
        ];
        break;
      case Tetromino.J:
        base = [
          const Point(0, 0),
          const Point(0, 1),
          const Point(1, 1),
          const Point(2, 1),
        ];
        break;
      case Tetromino.L:
        base = [
          const Point(2, 0),
          const Point(0, 1),
          const Point(1, 1),
          const Point(2, 1),
        ];
        break;
    }
    List<Point<int>> rotated = base;
    for (int i = 0; i < rot; i++) {
      rotated = rotated.map((p) => Point(3 - p.y, p.x)).toList();
    }
    final minX = rotated.map((p) => p.x).reduce(min);
    final minY = rotated.map((p) => p.y).reduce(min);
    rotated = rotated.map((p) => Point(p.x - minX, p.y - minY)).toList();
    return rotated;
  }
}

// --------------------------- RENDERING ---------------------------

const Map<Tetromino, Color> tetrominoColor = {
  Tetromino.I: Color(0xFF00FFFF),
  Tetromino.O: Color(0xFFFFFF00),
  Tetromino.T: Color(0xFFAA00FF),
  Tetromino.S: Color(0xFF00FF00),
  Tetromino.Z: Color(0xFFFF0000),
  Tetromino.J: Color(0xFF0000FF),
  Tetromino.L: Color(0xFFFFA500),
};

class BoardPainter extends CustomPainter {
  final TetrisGame game;
  BoardPainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / TetrisGame.cols;
    final cellH = size.height / TetrisGame.rows;
    final bgPaint = Paint()..color = const Color(0xFF111418);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;
    for (int x = 0; x <= TetrisGame.cols; x++) {
      final dx = x * cellW;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
    }
    for (int y = 0; y <= TetrisGame.rows; y++) {
      final dy = y * cellH;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    for (int y = 0; y < TetrisGame.rows; y++) {
      for (int x = 0; x < TetrisGame.cols; x++) {
        final color = game.board[y][x];
        if (color != null) {
          _drawCell(
            canvas,
            Rect.fromLTWH(x * cellW, y * cellH, cellW, cellH),
            color,
          );
        }
      }
    }

    final ghostPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white24;
    for (final gp in game.ghostCells) {
      final r = Rect.fromLTWH(gp.x * cellW, gp.y * cellH, cellW, cellH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        ghostPaint,
      );
    }

    final cColor = tetrominoColor[game.currentType]!;
    for (final c in game.currentCells) {
      final x = game.currentPos.x + c.x;
      final y = game.currentPos.y + c.y;
      if (y < 0) continue;
      _drawCell(
        canvas,
        Rect.fromLTWH(x * cellW, y * cellH, cellW, cellH),
        cColor,
      );
    }

    if (game.gameOver) {
      final paint = Paint()..color = const Color(0xAA000000);
      canvas.drawRect(Offset.zero & size, paint);
      final tp = TextPainter(
        text: const TextSpan(
          text: 'GAME OVER',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      tp.paint(canvas, Offset((size.width - tp.width) / 2, size.height * 0.4));
    }
  }

  void _drawCell(Canvas canvas, Rect rect, Color color) {
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1),
      const Radius.circular(4),
    );
    final fill = Paint()..color = color.withOpacity(0.95);
    canvas.drawRRect(rrect, fill);

    final light = Paint()..color = Colors.white.withOpacity(0.15);
    final dark = Paint()..color = Colors.black.withOpacity(0.3);

    canvas.drawLine(
      Offset(rrect.left, rrect.top),
      Offset(rrect.right, rrect.top),
      light,
    );
    canvas.drawLine(
      Offset(rrect.left, rrect.top),
      Offset(rrect.left, rrect.bottom),
      light,
    );
    canvas.drawLine(
      Offset(rrect.right, rrect.top),
      Offset(rrect.right, rrect.bottom),
      dark,
    );
    canvas.drawLine(
      Offset(rrect.left, rrect.bottom),
      Offset(rrect.right, rrect.bottom),
      dark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class NextPiecePainter extends CustomPainter {
  final TetrisGame game;
  NextPiecePainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 6;
    final bg = Paint()..color = const Color(0xFF0E1114);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      bg,
    );

    final Tetromino next = _peekNext(game);
    final cells = game._shapeCells(next, 0);
    final color = tetrominoColor[next]!;

    final minX = cells.map((p) => p.x).reduce(min).toDouble();
    final maxX = cells.map((p) => p.x).reduce(max).toDouble();
    final minY = cells.map((p) => p.y).reduce(min).toDouble();
    final maxY = cells.map((p) => p.y).reduce(max).toDouble();
    final pieceW = (maxX - minX + 1) * cell;
    final pieceH = (maxY - minY + 1) * cell;
    final origin = Offset(
      (size.width - pieceW) / 2,
      (size.height - pieceH) / 2,
    );

    for (final c in cells) {
      final r = Rect.fromLTWH(
        origin.dx + (c.x - minX) * cell,
        origin.dy + (c.y - minY) * cell,
        cell - 3,
        cell - 3,
      );
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
      final fill = Paint()..color = color;
      canvas.drawRRect(rr, fill);
    }
  }

  Tetromino _peekNext(TetrisGame g) {
    if (g._bag.isEmpty) {
      final temp = Tetromino.values.toList();
      return temp.first;
    }
    return g._bag.last;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
