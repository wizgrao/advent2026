import argv
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import simplifile

pub fn main() -> Nil {
  case run() {
    Ok(val) -> io.println(int.to_string(val))
    Error(e) -> io.println(string.inspect(e))
  }
}

type TreeError {
  ArgError
  FileError(simplifile.FileError)
}

fn get_file_config() -> Result(#(String, Bool), TreeError) {
  case argv.load().arguments {
    [file_name, "second"] -> Ok(#(file_name, True))
    [file_name] -> Ok(#(file_name, False))
    _ -> Error(ArgError)
  }
}

fn generate_candidates_tilt(s: Int, w: a, f: fn(Int, Int, a) -> a) {
  int.range(from: 1, to: s + 1, with: w, run: fn(w1, row) {
    int.range(from: 0, to: s + 1, with: w1, run: fn(w2, col) { f(row, col, w2) })
  })
}

fn generate_candidates_straight(s: Int, w: a, f: fn(Int, Int, a) -> a) {
  int.range(from: 1, to: s + 1, with: w, run: fn(w1, row) { f(row, 0, w1) })
}

type Coord =
  #(Int, Int)

type FoldState {
  FoldState(set.Set(Coord), Int)
}

fn square_fold_iter_fact(snd) {
  let generator = case snd {
    True -> generate_candidates_tilt
    False -> generate_candidates_straight
  }
  fn(state: FoldState, point: Coord) -> FoldState {
    let #(row, col) = point
    let FoldState(trees, acc) = state

    let squares =
      generator(int.max(row, col), acc, fn(row, col, new_acc) {
        case check_square(trees, point, row, col) {
          True -> new_acc + 1
          False -> new_acc
        }
      })

    FoldState(trees |> set.insert(point), squares)
  }
}

fn check_square(
  trees: set.Set(Coord),
  bottom_right: Coord,
  row: Int,
  col: Int,
) {
  let #(r, c) = bottom_right
  let top_left = #(r - row - col, c + col - row)
  let top_right = #(r - row, c + col)
  let bottom_left = #(r - col, c - row)

  [top_left, top_right, bottom_left] |> list.all(set.contains(trees, _))
}

fn run() -> Result(Int, TreeError) {
  use #(file_name, snd) <- result.try(get_file_config())
  use file <- result.map(
    simplifile.read(file_name) |> result.map_error(FileError),
  )

  let FoldState(_, value) =
    file
    |> string.split(on: "\n")
    |> list.filter_map(fn(line) {
      case
        line
        |> string.to_graphemes
        |> list.map(fn(grapheme) { grapheme == "#" })
      {
        [] -> Error(Nil)
        actual_line -> Ok(actual_line)
      }
    })
    |> list.index_map(fn(row, row_index) {
      list.index_map(row, fn(value, col_index) {
        #(row_index, col_index, value)
      })
    })
    |> list.flatten
    |> list.filter_map(fn(val) {
      case val {
        #(r, c, True) -> Ok(#(r, c))
        _ -> Error(Nil)
      }
    })
    |> list.fold(FoldState(set.new(), 0), square_fold_iter_fact(snd))
  value
}
