/// Expected failures the user can see, each with one plain message.
enum AppError {
  cameraUnavailable('No camera found. You can still enter the colours by hand.'),
  modelLoadFailed("The cube detector couldn't start. Try again or paint by hand."),
  invalidCube("Couldn't solve: check the stickers for mistakes."),
  solveTimeout("Couldn't solve in time: check the stickers for mistakes."),
  notAvailable('This puzzle can only be previewed for now.');

  const AppError(this.message);

  final String message;
}
