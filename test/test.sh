#!/usr/bin/env bats

setup () {
  name="legsta"
  bats_require_minimum_version 1.5.0
  dir=$(dirname "$BATS_TEST_FILENAME")
  cd "$dir"
  exe="$dir/../bin/$name"
  tab=$'\t'
  header_tsv="FILE${tab}SBT${tab}flaA${tab}pilE${tab}asd${tab}mip${tab}mompS${tab}proA${tab}neuA"
  header_csv="FILE,SBT,flaA,pilE,asd,mip,mompS,proA,neuA"
}

@test "Script syntax and warnings check" {
  run -0 perl -wc "$exe"
}

@test "Version" {
  run -0 --separate-stderr "$exe" --version
  [[ "$output" =~ ^${name}\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
  [[ -z "$stderr" ]]
}

@test "Help" {
  run -0 --separate-stderr "$exe" --help
  [[ "$output" =~ "SYNOPSIS" ]]
  [[ "$output" =~ "SBT" ]]
  [[ -z "$stderr" ]]
}

@test "No parameters" {
  run ! --separate-stderr "$exe"
  [[ -z "$output" ]]
  [[ "$stderr" =~ "USAGE" ]]
}

@test "Bad option" {
  run ! --separate-stderr "$exe" --doesnotexist
  [[ -z "$output" ]]
  [[ "$stderr" =~ "USAGE" ]]
}

@test "Null input" {
  run ! --separate-stderr "$exe" /dev/null
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}

@test "Nonexistent file" {
  run ! --separate-stderr "$exe" does_not_exist.fna
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}

@test "Directory input" {
  run ! --separate-stderr "$exe" "$dir"
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}

@test "Quiet mode suppresses info messages" {
  run -0 --separate-stderr "$exe" --quiet NC_006368.fna
  [[ -z "$stderr" ]]
  [[ "${#lines[@]}" -eq 2 ]]
}

@test "Quiet mode still reports errors" {
  run ! --separate-stderr "$exe" --quiet does_not_exist.fna
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}

@test "Normal input (TSV)" {
  run -0 --separate-stderr "$exe" NC_006368.fna
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == "$header_tsv" ]]
  [[ "${lines[1]}" == "NC_006368.fna${tab}1${tab}1${tab}4${tab}3${tab}1${tab}1${tab}1${tab}1" ]]
  [[ "$stderr" =~ "Loaded" ]]
}

@test "Option --noheader" {
  run -0 --separate-stderr "$exe" --quiet --noheader NC_006368.fna
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "NC_006368.fna${tab}1${tab}1${tab}4${tab}3${tab}1${tab}1${tab}1${tab}1" ]]
  [[ ! "$output" =~ "SBT" ]]
}

@test "Option --csv" {
  run -0 --separate-stderr "$exe" --quiet --csv NC_006368.fna
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == "$header_csv" ]]
  [[ "${lines[1]}" == "NC_006368.fna,1,1,4,3,1,1,1,1" ]]
  [[ ! "$output" =~ "${tab}" ]]
}

@test "Multiple input files" {
  run -0 --separate-stderr "$exe" --quiet --csv NC_006368.fna NC_018140.fna
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[0]}" == "$header_csv" ]]
  [[ "${lines[1]}" == "NC_006368.fna,1,1,4,3,1,1,1,1" ]]
  [[ "${lines[2]}" == "NC_018140.fna,734,2,6,17,1,1,8,11" ]]
}

@test "Newer SBT" {
  run -0 --separate-stderr "$exe" --quiet --noheader --csv NC_018140.fna
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "NC_018140.fna,734,2,6,17,1,1,8,11" ]]
}

@test "Missing allele" {
  run -0 --separate-stderr "$exe" --quiet --noheader --csv missing_flaA.fna
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "missing_flaA.fna,-,-,14,16,25,7,13,206" ]]
}

@test "Novel allele (bzip2)" {
  run -0 --separate-stderr "$exe" --quiet --noheader --csv FJBS01000000.fna.bz2
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "FJBS01000000.fna.bz2,-,3,10,1,3,14,9,?" ]]
}

@test "Compressed GenBank file" {
  run -0 --separate-stderr "$exe" --quiet --noheader --csv CR628336.1.gbk.gz
  [[ "${#lines[@]}" -eq 1 ]]
  [[ "${lines[0]}" == "CR628336.1.gbk.gz,1,1,4,3,1,1,1,1" ]]
}

@test "Option --dbdir" {
  run -0 --separate-stderr "$exe" --quiet --noheader --csv --dbdir "$dir/../db" NC_006368.fna
  [[ "${lines[0]}" == "NC_006368.fna,1,1,4,3,1,1,1,1" ]]
}

@test "Bad --dbdir" {
  run ! --separate-stderr "$exe" --dbdir "$BATS_TEST_TMPDIR" NC_006368.fna
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}

@test "Option --debug" {
  run -0 --separate-stderr "$exe" --debug --noheader --csv NC_006368.fna
  [[ "${lines[0]}" == "NC_006368.fna,1,1,4,3,1,1,1,1" ]]
  [[ "$stderr" =~ "Genotyping" ]]
  [[ "$stderr" =~ "Allele" ]]
}

@test "CSV escaping for filename with comma" {
  local csv_in="$BATS_TEST_TMPDIR/sample,1.fna"
  cp "$dir/NC_006368.fna" "$csv_in"
  run -0 --separate-stderr "$exe" --quiet --noheader --csv "$csv_in"
  [[ "${lines[0]}" == "\"${csv_in}\",1,1,4,3,1,1,1,1" ]]
}

@test "Invalid input file format" {
  local bad_in="$BATS_TEST_TMPDIR/invalid.txt"
  echo "not a valid sequence file" > "$bad_in"
  run ! --separate-stderr "$exe" --noheader "$bad_in"
  [[ -z "$output" ]]
  [[ "$stderr" =~ "ERROR:" ]]
}
