import advent/lib
import gleam/float
import gleam/int
import gleam/result
import gleam/string
import glearray

fn unsafe_sqrt(x) {
  float.square_root(x) |> result.unwrap(0.0)
}

fn triangle(n) {
  { n * { n + 1 } } / 2
}

fn inv_triangle(k) {
  { -1.0 +. unsafe_sqrt(1.0 +. 8.0 *. k) } /. 2.0
}

fn reduce_step(k: Int, size: Int) {
  let k_add = k - size
  let produced_step =
    k_add |> int.to_float |> inv_triangle |> float.ceiling |> float.round
  let offset = k - triangle(produced_step - 1)
  let inverted_offset = produced_step - offset
  produced_step + inverted_offset + size
}

fn reduce_fully(k: Int, size: Int) {
  case k <= size {
    True -> k
    False -> reduce_fully(reduce_step(k, size), size)
  }
}

fn get_character(seed: glearray.Array(String), k: Int) {
  let size = seed |> glearray.length
  let final_index = reduce_fully(k, size) - 1
  seed |> glearray.get_or_default(final_index, "")
}

fn get_password(seed: String, start: Int, len: Int) {
  let seed = seed |> string.to_graphemes |> glearray.from_list
  int.range(start, start + len, "", fn(acc, i) { acc <> get_character(seed, i) })
}

fn snd_part(x) {
  x
  |> string.split_once(": ")
  |> result.replace_error(lib.OtherError(x <> " does not contain : "))
  |> result.map(fn(x) { x.1 })
}

fn to_int(x) {
  x |> int.parse |> result.replace_error(lib.OtherError(x <> " cannot be int"))
}

fn run(file: String, second: Bool) -> Result(String, lib.AdventError) {
  use #(seed, start, len) <- result.map(case file |> string.split("\n") {
    [seed_line, start_line, length_line, ..] -> {
      use seed <- result.try(snd_part(seed_line))
      use start <- result.try(start_line |> snd_part |> result.try(to_int))
      use len <- result.map(length_line |> snd_part |> result.try(to_int))
      #(seed, start, len)
    }
    _ -> Error(lib.OtherError("not enough lines"))
  })
  let start =
    start
    + case second {
      True -> 100_000_000_000_000
      False -> 0
    }
  get_password(seed, start, len)
}

pub fn get_config() -> lib.AdventConfig {
  #("password", run)
}
