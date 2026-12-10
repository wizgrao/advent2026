import advent/lib
import advent/linear
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import glearray

type Predicate {
  At(Int, Int)
  From(Int, Int, String)
  Between(String, String)
}

fn parse_at(label, line) {
  use #(s1, s2) <- try_empt(string.split_once(line, ","))
  use n1 <- try_empt(int.parse(s1))
  use n2 <- try_empt(int.parse(s2))
  [#(label, At(n1, n2))]
}

fn parse_between(label, line) {
  use #(s1, s2) <- try_empt(string.split_once(line, " and "))
  [
    #(label, Between(s1, s2)),
  ]
}

fn parse_from(label, line) {
  use #(delta_string, from_label) <- try_empt(string.split_once(line, " from "))
  use #(xs, ys) <- try_empt(string.split_once(delta_string, ","))
  use x <- try_empt(int.parse(xs))
  use y <- try_empt(int.parse(ys))
  [#(label, From(x, y, from_label))]
}

fn try_empt(r: Result(a, b), f: fn(a) -> List(c)) -> List(c) {
  case r {
    Ok(x) -> f(x)
    Error(_) -> []
  }
}

type IndexStore {
  IndexStore(Dict(String, Int), Int)
}

fn new_store() {
  IndexStore(dict.new(), 0)
}

fn from_fn(size, f) {
  use acc, i <- int.range(0, size, [])
  let j = size - 1 - i
  [f(j), ..acc]
}

fn get_key(is: IndexStore, key: String) -> Int {
  let IndexStore(index_dict, max_index) = is
  case dict.get(index_dict, key) {
    Ok(idx) -> idx
    _ -> max_index + 1
  }
}

fn put(is: IndexStore, key: String) -> IndexStore {
  let IndexStore(index_dict, max_index) = is
  case dict.get(index_dict, key) {
    Ok(_) -> is
    _ -> IndexStore(dict.insert(index_dict, key, max_index), max_index + 1)
  }
}

fn from_entries(size: Int, entries: List(#(Int, Float))) {
  let entries = dict.from_list(entries)
  use i <- from_fn(size)
  case entries |> dict.get(i) {
    Ok(a) -> a
    Error(_) -> 0.0
  }
}

fn row_to_list(is: IndexStore, row: #(String, Predicate)) {
  let #(string, predicate) = row
  let IndexStore(_, size) = is

  case predicate {
    At(x, y) ->
      from_entries(size + 2, [
        #(is |> get_key(string), 1.0),
        #(size, int.to_float(x)),
        #(size + 1, int.to_float(y)),
      ])
    From(x, y, other) ->
      from_entries(size + 2, [
        #(is |> get_key(string), 1.0),
        #(is |> get_key(other), -1.0),
        #(size, int.to_float(x)),
        #(size + 1, int.to_float(y)),
      ])
    Between(left, right) ->
      from_entries(size + 2, [
        #(is |> get_key(string), 1.0),
        #(is |> get_key(left), -0.5),
        #(is |> get_key(right), -0.5),
      ])
  }
}

fn read_line(line) -> List(#(String, Predicate)) {
  use #(label, rest) <- try_empt(string.split_once(line, " is "))
  case rest {
    "at " <> coord_string -> parse_at(label, coord_string)
    "between " <> between_string -> parse_between(label, between_string)
    from_string -> parse_from(label, from_string)
  }
}

fn run(file: String, second: Bool) -> Result(String, lib.AdventError) {
  let graph =
    file
    |> string.split("\n")
    |> list.flat_map(read_line)

  let store = new_store()

  let store =
    graph
    |> list.fold(store, fn(store, element) {
      case element {
        #(label, At(_, _)) -> store |> put(label)
        #(label, From(_, _, from)) -> store |> put(label) |> put(from)
        #(label, Between(left, right)) ->
          store |> put(label) |> put(left) |> put(right)
      }
    })

  let IndexStore(_, size) = store

  let find_label = case second {
    True -> "X"
    False -> "SHOVEL"
  }
  let find_index = store |> get_key(find_label)

  let result_matrix =
    graph
    |> list.map(row_to_list(store, _))
    |> linear.from_list
    |> linear.reduced_row_echelon_form

  result_matrix
  |> glearray.to_list
  |> list.fold(None, fn(state, row) {
    case state, row |> linear.first_nonzero_index == Some(find_index) {
      None, True ->
        Some(#(
          row |> glearray.get_or_default(size, 0.0),
          row |> glearray.get_or_default(size + 1, 0.0),
        ))
      x, _ -> x
    }
  })
  |> string.inspect
  |> Ok
}

pub fn get_config() -> lib.AdventConfig {
  #("quantum", run)
}
