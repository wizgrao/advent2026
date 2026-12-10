import advent/lib
import gleam/int
import gleam/list
import gleam/result
import gleam/set
import gleam/string

type Button {
  Num(Int)
  Mul(Int)
  Div(Int)
  Replace(Int, Int)
  Oct
}

fn or_zero(x: Result(Int, a)) -> Int {
  result.unwrap(x, 0)
}

fn apply_button_cap(num: Int, b: Button) -> Int {
  case apply_button(num, b) {
    x if x < 10_000 -> x
    _ -> num
  }
}

fn apply_button(num: Int, b: Button) -> Int {
  case num, b {
    num, Num(x) -> 10 * num + x
    num, Mul(x) -> num * x
    num, Div(x) -> num / x
    num, Replace(x, y) ->
      num
      |> int.to_string
      |> string.replace(x |> int.to_string(), y |> int.to_string())
      |> int.parse
      |> or_zero
    num, Oct -> num |> int.to_base8 |> int.parse |> or_zero
  }
}

fn fixed_point(x, buttons) {
  case apply_all(x, apply_button_cap, buttons) {
    y if y == x -> y
    y -> fixed_point(y, buttons)
  }
}

fn apply_all(
  vals: set.Set(a),
  apply_func: fn(a, b) -> a,
  buttons: List(b),
) -> set.Set(a) {
  use acc, button <- list.fold(buttons, vals)
  acc |> set.union(vals |> set.map(apply_func(_, button)))
}

fn both(v: #(Result(a, b), Result(c, b))) -> Result(#(a, c), b) {
  let #(a, b) = v
  use a <- result.try(a)
  use b <- result.map(b)
  #(a, b)
}

fn map2(x: #(a, a), f: fn(a) -> b) -> #(b, b) {
  let #(a, b) = x
  #(f(a), f(b))
}

fn apply2(x: #(a, b), f: fn(a, b) -> c) -> c {
  let #(a, b) = x
  f(a, b)
}

fn parse_button(value: String) -> Result(Button, Nil) {
  case value {
    "bksp" -> Ok(Div(10))
    "oct" -> Ok(Oct)
    "*" <> a -> int.parse(a) |> result.map(Mul)
    "/" <> a -> int.parse(a) |> result.map(Div)
    candidate -> {
      case candidate |> string.split_once("->") {
        Ok(val) ->
          val |> map2(int.parse) |> both |> result.map(apply2(_, Replace))
        Error(_) -> candidate |> int.parse |> result.map(Num)
      }
    }
  }
}

fn run(file: String, second: Bool) -> Result(String, lib.AdventError) {
  use buttons <- result.map(
    file
    |> string.replace("\n", "")
    |> string.replace("[", "")
    |> string.replace("]", "")
    |> string.split(" ")
    |> list.map(parse_button)
    |> result.all
    |> result.replace_error(lib.OtherError("parsing buttons")),
  )

  case second {
    False -> {
      set.from_list([0])
      |> apply_all(apply_button, buttons)
      |> apply_all(apply_button, buttons)
      |> apply_all(apply_button, buttons)
      |> set.to_list
      |> int.sum
      |> string.inspect
    }
    True -> {
      set.from_list([0])
      |> fixed_point(buttons)
      |> set.to_list
      |> int.sum
      |> string.inspect
    }
  }
}

pub fn get_config() -> lib.AdventConfig {
  #("smoke", run)
}
