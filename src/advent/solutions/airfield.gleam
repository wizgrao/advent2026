import advent/lib
import gleam/dict.{type Dict}
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/set.{type Set}
import gleam/string

// this one was bad lol

type Line {
  Line(Int, List(Int))
}

fn parse_line(line: String) -> Result(Line, Nil) {
  use #(idx, adjs) <- result.try(line |> string.split_once("-"))
  use idx_int <- result.try(int.parse(idx))
  use adj_list_idxs <- result.map(
    adjs |> string.split(",") |> list.map(int.parse) |> result.all,
  )
  Line(idx_int, adj_list_idxs)
}

type Node =
  set.Set(Int)

type BFSState {
  BFSState(step: Int, frontier: Set(Int), entries: Dict(Int, Int))
}

type Coord =
  #(Int, Int)

fn l1(a: Coord, b: Coord) {
  int.absolute_value(a.0 - b.0) + int.absolute_value(a.1 - b.1)
}

fn plus(c1: Coord, c2: Coord) -> Coord {
  #(c1.0 + c2.0, c1.1 + c2.1)
}

fn m2(a: List(a), b: List(b), f: fn(a, b) -> Result(c, d)) -> List(c) {
  a |> list.flat_map(fn(aa) { b |> list.filter_map(f(aa, _)) })
}

fn triangulate(c1: Coord, c2: Coord, c3: Coord, d1: Int, d2: Int, d3: Int) {
  echo #(d1, d2, d3)
  int.range(0, d1 + 1, [], fn(state, n) {
    let top_left = c1 |> plus(#(-n, -d1 + n))
    let top_right = c1 |> plus(#(-d1 + n, n))
    let bottom_left = c1 |> plus(#(d1 - n, -n))
    let bottom_right = c1 |> plus(#(n, d1 - n))
    [top_left, top_right, bottom_left, bottom_right]
    |> list.fold(state, fn(state, coord) {
      case l1(c2, coord) == d2, l1(c3, coord) == d3 {
        True, True -> [coord, ..state]
        _, _ -> state
      }
    })
  })
}

fn bfs_iter(state: BFSState, graph: Graph) {
  let BFSState(step:, frontier:, entries:) = state

  let #(entries, frontier) =
    frontier
    |> set.fold(#(entries, set.new()), fn(state, frontier_entry) {
      case graph |> dict.get(frontier_entry) {
        Ok(connections) -> {
          connections
          |> set.fold(state, fn(state, connection) {
            let #(entries, frontier) = state
            case entries |> dict.get(connection) {
              Error(_) -> #(
                entries |> dict.insert(connection, step),
                frontier |> set.insert(connection),
              )
              _ -> state
            }
          })
        }
        Error(_) -> state
      }
    })

  case frontier |> set.size {
    0 -> entries
    _ -> bfs_iter(BFSState(step: step + 1, frontier:, entries:), graph)
  }
}

fn bfs(graph: Dict(Int, Set(Int)), idx: Int) -> Dict(Int, Int) {
  bfs_iter(
    BFSState(
      step: 1,
      frontier: set.from_list([idx]),
      entries: dict.from_list([#(idx, 0)]),
    ),
    graph,
  )
}

type Graph =
  Dict(Int, Node)

fn process_line(graph: Graph, line: Line) -> Dict(Int, Set(Int)) {
  let Line(from, to) = line
  let graph =
    graph
    |> dict.upsert(update: from, with: fn(x) {
      set.union(set.from_list(to), case x {
        Some(x) -> x
        None -> set.new()
      })
    })

  to
  |> list.fold(graph, fn(graph_state, node_index) {
    graph_state
    |> dict.upsert(update: node_index, with: fn(x) {
      case x {
        Some(value) -> set.insert(value, from)
        None -> set.from_list([from])
      }
    })
  })
}

fn iter(adj: Graph, graph: Graph) -> Int {
  echo "starting iter"
  let #(new_graph, found) =
    graph
    |> dict.fold(
      #(graph, None),
      fn(state: #(Graph, Option(#(Int, Int))), from: Int, to: Node) {
        let #(graph_state, found) = state

        let new_adj =
          to
          |> set.fold(to, fn(acc, to_idx) {
            case adj |> dict.get(to_idx) {
              Ok(to_adj) -> set.union(acc, to_adj)
              Error(_) -> acc
            }
          })
        //echo from
        //echo old_adj |> set.to_list
        //echo new_adj |> set.to_list
        let graph_state = graph_state |> dict.insert(from, new_adj)
        let found = case found, new_adj |> set.size {
          Some(#(_, size)), new_size if new_size > size ->
            Some(#(from, new_size))
          None, new_size -> Some(#(from, new_size))
          old_found, _ -> old_found
        }
        #(graph_state, found)
      },
    )
  io.println(found |> string.inspect)

  case found, dict.size(adj) {
    Some(#(idx, size)), adj_size if size >= adj_size -> idx
    _, _ -> iter(adj, new_graph)
  }
}

fn calc_pos(graph, idx) {
  let dists = bfs(graph, idx)
  use d1 <- result.try(
    dists
    |> dict.get(906)
    |> result.replace_error(lib.OtherError("1 not found")),
  )
  use d2 <- result.try(
    dists
    |> dict.get(1207)
    |> result.replace_error(lib.OtherError("2 not found")),
  )
  use d3 <- result.map(
    dists
    |> dict.get(1667)
    |> result.replace_error(lib.OtherError("3 not found")),
  )
  let c1 = #(60, 26)
  let c2 = #(20, 26)
  let c3 = #(60, 66)
  triangulate(c1, c2, c3, d1, d2, d3)
}

fn run(file: String, second: Bool) -> Result(String, lib.AdventError) {
  let graph =
    file
    |> string.split("\n")
    |> list.filter_map(parse_line)
    |> list.fold(dict.new(), process_line)

  case second {
    False ->
      graph
      |> iter(graph)
      |> string.inspect
      |> Ok
    True -> {
      let corners =
        graph |> dict.filter(fn(_, b) { set.size(b) == 2 }) |> dict.to_list

      echo "===corners==="
      use corner_cand <- result.try(
        corners |> list.map(fn(x) { calc_pos(graph, x.0) }) |> result.all,
      )

      echo list.combination_pairs(corner_cand |> list.zip(corners))
        |> list.flat_map(fn(x) {
          let #(a, b) = x
          use #(ax, ay), #(bx, by) <- m2(a.0, b.0)
          case
            { ax == bx && int.absolute_value(ay - by) == 40 }
            || { ay == by && int.absolute_value(ax - bx) == 40 }
          {
            True -> Ok(#(a.1.0, #(ax, ay), b.1.0, #(bx, by)))
            False -> Error(Nil)
          }
        })
      echo dict.size(graph)

      Ok(calc_pos(graph, 2026) |> string.inspect)
    }
  }
}

pub fn get_config() -> lib.AdventConfig {
  #("airfield", run)
}
