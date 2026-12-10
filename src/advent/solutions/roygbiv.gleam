import advent/lib
import gleam/function
import gleam/int
import gleam/list
import gleam/string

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

fn get_delta(traveled, to) {
  case int.modulo(to - traveled, 6) {
    Ok(d) if d > 0 -> d
    Ok(d) -> d + 6
    _ -> 0
  }
}

fn run(file, second) -> Result(String, lib.AdventError) {
  let arranger = case second {
    True -> fn(x) { x |> list.sort(int.compare) |> list.reverse }
    False -> function.identity
  }
  file
  |> string.to_graphemes
  |> list.filter_map(get_color_index)
  |> arranger
  |> list.fold(0, fn(traveled, new_color_index) {
    traveled + get_delta(traveled, new_color_index)
  })
  |> string.inspect
  |> Ok
}

pub fn get_config() -> lib.AdventConfig {
  #("roygbv", run)
}
