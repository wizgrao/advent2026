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

type ColorError {
  ArgError
  FileError(simplifile.FileError)
}

fn get_color_index(grapheme: String) {
  case grapheme {
    "r" -> Ok(6)
    "o" -> Ok(1)
    "y" -> Ok(2)
    "g" -> Ok(3)
    "b" -> Ok(4)
    "v" -> Ok(5)
    _ -> Error(Nil)
  }
}

fn get_delta(current, to) {
  case to - current {
    d if d > 0 -> d
    d -> d + 6
  }
}

fn get_file_config() -> Result(#(String, Bool), ColorError) {
  case argv.load().arguments {
    [file_name, "elf"] -> Ok(#(file_name, True))
    [file_name] -> Ok(#(file_name, False))
    _ -> Error(ArgError)
  }
}

fn id(x) {
  x
}

fn run() -> Result(Int, ColorError) {
  use #(file_name, elf) <- result.try(get_file_config())
  let arranger = case elf {
    True -> fn(x) { x |> list.sort(int.compare) |> list.reverse }
    False -> id
  }
  use file <- result.map(
    simplifile.read(file_name) |> result.map_error(FileError),
  )

  let #(total, _last_color) =
    file
    |> string.to_graphemes
    |> list.filter_map(get_color_index)
    |> arranger
    |> list.fold(#(0, 6), fn(acc, new_color_index) {
      let #(traveled, last_color_index) = acc
      #(
        traveled + get_delta(last_color_index, new_color_index),
        new_color_index,
      )
    })
  total
}
