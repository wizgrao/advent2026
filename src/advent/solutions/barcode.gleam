import advent/lib
import gleam/int
import gleam/list
import gleam/result
import gleam/string

fn combine(
  left: List(String),
  right: List(String),
) -> Result(List(String), Nil) {
  list.zip(left, right)
  |> list.map(fn(entry) {
    case entry {
      #(l, r) if l == r -> Ok(l)
      #(l, "?") -> Ok(l)
      #("?", r) -> Ok(r)
      _ -> Error(Nil)
    }
  })
  |> result.all
}

fn check_chunks(chunks: List(List(String))) -> Result(List(String), Nil) {
  use #(first, rest) <- result.try(case chunks {
    [first, ..rest] -> Ok(#(first, rest))
    [] -> Error(Nil)
  })
  rest |> list.try_fold(first, combine)
}

fn find_minimum_instruction_set(barcode: List(String), min: Int) -> Int {
  let chunk_works = barcode |> list.sized_chunk(min) |> check_chunks
  case chunk_works {
    Ok(_) -> min
    Error(_) -> find_minimum_instruction_set(barcode, min + 1)
  }
}

fn nonempty(l) {
  case l {
    [fst, ..rest] -> Ok([fst, ..rest])
    _ -> Error(Nil)
  }
}

fn run(file: String, second: Bool) -> Result(String, lib.AdventError) {
  let combine = fn(x) {
    case second {
      True -> [list.flatten(x)]
      False -> x
    }
  }
  file
  |> string.split(on: "\n")
  |> list.map(string.to_graphemes)
  |> list.filter_map(nonempty)
  |> combine
  |> list.map(find_minimum_instruction_set(_, 1))
  |> int.sum
  |> string.inspect
  |> Ok
}

pub fn get_config() -> lib.AdventConfig {
  #("barcode", run)
}
