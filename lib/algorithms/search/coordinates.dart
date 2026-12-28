import 'cubie_cube.dart';

// Coordinates: numbers that describe one aspect of a cube (twist, flip,
// which slots some pieces occupy...). Search tables are indexed by them.
// Coordinates shared by the search solvers.

/// Corner twist, 0..2186 (last corner is implied).
int twistOf(CubieCube c) {
  var t = 0;
  for (var i = 0; i < cornerCount - 1; i++) {
    t = 3 * t + c.co[i];
  }
  return t;
}

void setTwist(CubieCube c, int twist) {
  var sum = 0;
  for (var i = cornerCount - 2; i >= 0; i--) {
    c.co[i] = twist % 3;
    sum += c.co[i];
    twist ~/= 3;
  }
  c.co[cornerCount - 1] = (3 - sum % 3) % 3;
}

/// Edge flip, 0..2047 (last edge is implied).
int flipOf(CubieCube c) {
  var f = 0;
  for (var i = 0; i < edgeCount - 1; i++) {
    f = 2 * f + c.eo[i];
  }
  return f;
}

void setFlip(CubieCube c, int flip) {
  var sum = 0;
  for (var i = edgeCount - 2; i >= 0; i--) {
    c.eo[i] = flip % 2;
    sum += c.eo[i];
    flip ~/= 2;
  }
  c.eo[edgeCount - 1] = sum % 2;
}

/// Lehmer rank of a permutation of `0..n-1` (n ≤ 12), 0..n!-1.
int permRank(List<int> perm) {
  final n = perm.length;
  var rank = 0;
  for (var i = 0; i < n; i++) {
    var smaller = 0;
    for (var j = i + 1; j < n; j++) {
      if (perm[j] < perm[i]) smaller++;
    }
    rank = rank * (n - i) + smaller;
  }
  return rank;
}

/// Inverse of [permRank].
List<int> permUnrank(int rank, int n) {
  final digits = List.filled(n, 0);
  for (var i = n - 1; i >= 0; i--) {
    digits[i] = rank % (n - i);
    rank ~/= n - i;
  }
  final left = List.generate(n, (i) => i);
  return [for (final d in digits) left.removeAt(d)];
}

final List<List<int>> _binomial = [
  for (var n = 0; n <= 12; n++) [for (var k = 0; k <= 12; k++) k > n ? 0 : _choose(n, k)],
];

int _choose(int n, int k) {
  var r = 1;
  for (var i = 0; i < k; i++) {
    r = r * (n - i) ~/ (i + 1);
  }
  return r;
}

/// Rank of the set of slots whose entry satisfies [inSet], among
/// `C(slots.length, k)` (combinatorial number system).
int combinationRank(List<bool> inSet) {
  var rank = 0;
  var k = 0;
  for (var i = 0; i < inSet.length; i++) {
    if (inSet[i]) {
      k++;
      rank += _binomial[i][k];
    }
  }
  return rank;
}

/// Inverse of [combinationRank] for [n] slots holding [k] members.
List<bool> combinationUnrank(int rank, int n, int k) {
  final out = List.filled(n, false);
  for (var i = n - 1; i >= 0 && k > 0; i--) {
    if (_binomial[i][k] <= rank) {
      rank -= _binomial[i][k];
      out[i] = true;
      k--;
    }
  }
  return out;
}

int binomial(int n, int k) => _binomial[n][k];

/// Slice coordinate: which 4 of the 12 edge slots hold E-slice edges
/// (FR, FL, BL, BR), 0..494.
int sliceOf(CubieCube c) => combinationRank([for (final e in c.ep) e >= 8]);

void setSlice(CubieCube c, int slice) {
  final inSlice = combinationUnrank(slice, 12, 4);
  var nextSlice = 8;
  var nextOther = 0;
  for (var i = 0; i < 12; i++) {
    c.ep[i] = inSlice[i] ? nextSlice++ : nextOther++;
  }
}
