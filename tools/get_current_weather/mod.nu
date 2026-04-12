export def main [payload: record<location: string>] {
  wttr --format 1 $payload.location
}
