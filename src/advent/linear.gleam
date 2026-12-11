import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import glearray.{type Array}

const eps: Float = 0.0001

pub type Vec =
  Array(Float)

pub type Mat =
  Array(Vec)

fn amap(array: Array(a), mapper: fn(a) -> b) -> Array(b) {
  array |> glearray.to_list |> list.map(mapper) |> glearray.from_list
}

fn a_index_map(array: Array(a), mapper: fn(a, Int) -> b) -> Array(b) {
  array |> glearray.to_list |> list.index_map(mapper) |> glearray.from_list
}

pub fn swap(m1: Mat, r1: Int, r2: Int) -> Array(Array(Float)) {
  m1
  |> a_index_map(fn(row, index) {
    case index == r1, index == r2 {
      True, _ -> m1 |> glearray.get_or_default(r2, glearray.new())
      _, True -> m1 |> glearray.get_or_default(r1, glearray.new())
      _, _ -> row
    }
  })
}

pub fn scale_vec(v: Vec, s: Float) -> Array(Float) {
  v |> amap(float.multiply(_, s))
}

pub fn add_vec(v1: Vec, v2: Vec) -> Array(Float) {
  list.map2(v1 |> glearray.to_list, v2 |> glearray.to_list, float.add)
  |> glearray.from_list
}

pub fn empty() -> Array(a) {
  glearray.new()
}

pub fn get_unsafe(x: Array(Array(a)), i: Int) -> Array(a) {
  glearray.get_or_default(x, i, empty())
}

pub fn scale(m1: Mat, r: Int, s: Float) -> Mat {
  m1
  |> a_index_map(fn(row, index) {
    case index == r {
      True ->
        row
        |> amap(float.multiply(s, _))
      False -> row
    }
  })
}

// r_i <- r_i + k * r_j
pub fn add(m1: Mat, ri: Int, rj: Int, k: Float) -> Mat {
  use row, i <- a_index_map(m1)
  case i == ri {
    False -> row
    True -> row |> add_vec(scale_vec(m1 |> get_unsafe(rj), k))
  }
}

pub fn from_list(l: List(List(a))) -> Array(Array(a)) {
  glearray.from_list(l |> list.map(glearray.from_list))
}

fn z(x: Float) -> Bool {
  float.absolute_value(x) <. eps
}

pub fn first_nonzero_index(v: Vec) -> Option(Int) {
  use state, i <- int.range(0, glearray.length(v), None)
  case state, z(v |> glearray.get_or_default(i, 0.0)) {
    Some(n), _ -> Some(n)
    None, True -> None
    None, _ -> Some(i)
  }
}

fn place_pivot_in_row(m: Mat, r: Int) -> Option(#(Array(Array(Float)), Int)) {
  let found_indices =
    int.range(r, glearray.length(m), None, fn(state, i) {
      let current_row = m |> get_unsafe(i)
      let nonzero_index = current_row |> first_nonzero_index
      case state, nonzero_index {
        None, Some(col) -> Some(#(i, col))
        Some(#(_, old_col)), Some(col) if col < old_col -> Some(#(i, col))
        other, _ -> other
      }
    })
  case found_indices {
    None -> None
    Some(#(row, col)) -> Some(#(swap(m, r, row), col))
  }
}

fn echelon_row(m: Mat, r: Int) -> Array(Array(Float)) {
  case place_pivot_in_row(m, r) {
    Some(#(m, col)) -> {
      let pivot_row = get_unsafe(m, r)
      let pivot_value = glearray.get_or_default(pivot_row, col, 1.0)
      let m = m |> scale(r, 1.0 /. pivot_value)
      int.range(r + 1, glearray.length(m), m, fn(m, i) {
        let current_row = get_unsafe(m, i)
        add(
          m,
          i,
          r,
          -1.0 *. { current_row |> glearray.get_or_default(col, 0.0) },
        )
      })
    }
    None -> m
  }
}

pub fn row_echelon_form(m: Array(Array(Float))) -> Array(Array(Float)) {
  int.range(0, glearray.length(m), m, fn(m, i) { echelon_row(m, i) })
}

fn try_option(o: Option(a), fb: b, f: fn(a) -> b) -> b {
  case o {
    Some(x) -> f(x)
    _ -> fb
  }
}

fn eliminate_above_pivot(m: Mat, row: Int) -> Mat {
  let pivot_row = get_unsafe(m, row)
  use col <- try_option(first_nonzero_index(pivot_row), m)
  use m, i <- int.range(0, row, m)
  let current_row = get_unsafe(m, i)
  let current_val = glearray.get_or_default(current_row, col, 0.0)
  m |> add(i, row, -1.0 *. current_val)
}

pub fn reduced_row_echelon_form(m: Mat) -> Mat {
  let m = row_echelon_form(m)
  use m, i <- int.range(1, glearray.length(m), m)
  eliminate_above_pivot(m, i)
}

pub fn main() -> Array(Array(Float)) {
  echo from_list([
      [1.0, 2.0, 3.0, 4.0],
      [3.0, 4.0, 5.0, 6.0],
      [7.0, 8.0, 9.0, 10.0],
    ])
    |> reduced_row_echelon_form
}
