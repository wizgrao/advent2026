import advent/lib
import advent/solutions/barcode
import advent/solutions/dusty
import advent/solutions/roygbiv
import advent/solutions/smoke
import advent/solutions/tree
import gleam/dict
import gleam/int
import gleam/io
import gleam/result
import gleam/string
import gleam/time/duration
import gleam/time/timestamp
import simplifile

pub fn main() -> Nil {
  io.println("starting")
  let start = timestamp.system_time()
  case run() {
    Ok(x) -> io.println(int.to_string(x))
    Error(lib.ArgError) -> io.println("invalid argument format")
    Error(lib.SolutionNotFound) -> io.println("no solution found")
    Error(lib.FileError(file_error)) ->
      io.println("file error:" <> string.inspect(file_error))
    Error(lib.OtherError(string)) -> io.println("error: " <> string)
  }
  let end = timestamp.system_time()
  let diff = timestamp.difference(start, end)
  let millis = diff |> duration.to_milliseconds
  io.println("completed in " <> int.to_string(millis) <> "ms")
}

pub fn run() -> Result(Int, lib.AdventError) {
  let solutions =
    [
      tree.get_config(),
      roygbiv.get_config(),
      dusty.get_config(),
      barcode.get_config(),
      smoke.get_config(),
    ]
    |> dict.from_list
  use config <- result.try(lib.get_advent_config())
  let lib.AdventArgs(problem:, file_name:, second:) = config
  use runner <- result.try(
    solutions |> dict.get(problem) |> result.replace_error(lib.SolutionNotFound),
  )

  use problem <- result.try(
    simplifile.read(file_name) |> result.map_error(lib.FileError),
  )
  runner(problem, second)
}
