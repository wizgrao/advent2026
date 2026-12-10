import argv
import simplifile

pub type AdventSolutionRuner =
  fn(String, Bool) -> Result(String, AdventError)

pub type AdventConfig =
  #(String, AdventSolutionRuner)

pub type AdventError {
  ArgError
  SolutionNotFound
  FileError(simplifile.FileError)
  OtherError(String)
}

pub type AdventArgs {
  AdventArgs(problem: String, file_name: String, second: Bool)
}

pub fn get_advent_config() -> Result(AdventArgs, AdventError) {
  case argv.load().arguments {
    [problem, file_name, "second"] -> Ok(AdventArgs(problem, file_name, True))
    [problem, file_name] -> Ok(AdventArgs(problem, file_name, False))
    _ -> Error(ArgError)
  }
}
