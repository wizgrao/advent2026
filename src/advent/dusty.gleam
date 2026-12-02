import argv
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

pub fn main() -> Nil {
  case run() {
    Ok(val) -> io.println(int.to_string(val))
    Error(e) -> io.println(string.inspect(e))
  }
}

type DustyError {
  ArgError
  FileError(simplifile.FileError)
  Empty
}

fn get_file_config() -> Result(#(String, Bool), DustyError) {
  case argv.load().arguments {
    [file_name] -> Ok(#(file_name, False))
    [file_name, "rev"] -> Ok(#(file_name, True))
    _ -> Error(ArgError)
  }
}

fn run() -> Result(Int, DustyError) {
  use #(file_name, rev) <- result.try(get_file_config())
  use file <- result.try(
    simplifile.read(file_name) |> result.map_error(FileError),
  )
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
    case rev {
      True -> int.compare(counta, countb)
      False -> int.compare(countb, counta)
    }
  })
  |> list.take(3)
  |> list.map(fn(a) { a.0 })
  |> list.reduce(int.multiply)
  |> result.replace_error(Empty)
}
