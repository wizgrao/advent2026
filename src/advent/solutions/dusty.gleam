import advent/lib
import gleam/int
import gleam/list
import gleam/result
import gleam/string

fn run(file, second) -> Result(String, lib.AdventError) {
  file
  |> string.split(on: "\n")
  |> list.filter_map(int.parse)
  |> list.sort(by: int.compare)
  |> list.fold([], fn(state, new) {
    case state {
      [#(curr, count), ..rest] if new == curr -> [#(curr, count + 1), ..rest]
      rest -> [#(new, 1), ..rest]
    }
  })
  |> list.sort(fn(a, b) {
    let #(_, counta) = a
    let #(_, countb) = b
    case second {
      True -> int.compare(counta, countb)
      False -> int.compare(countb, counta)
    }
  })
  |> list.take(3)
  |> list.map(fn(a) { a.0 })
  |> list.reduce(int.multiply)
  |> result.replace_error(lib.OtherError("not enough ids"))
  |> result.map(string.inspect)
}

pub fn get_config() -> lib.AdventConfig {
  #("dusty", run)
}
