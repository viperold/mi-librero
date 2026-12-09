class BookFormValidators {
  BookFormValidators._();

  static String? requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }

    return null;
  }

  static String? pages(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final pages = int.tryParse(text);

    if (pages == null || pages <= 0) {
      return 'Ingresa una cantidad de páginas válida.';
    }

    return null;
  }

  static String? rating(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final rating = double.tryParse(text.replaceAll(',', '.'));

    if (rating == null || !rating.isFinite || rating < 1 || rating > 10) {
      return 'Ingresa una clasificación entre 1 y 10.';
    }

    if (!RegExp(r'^\d{1,2}([.,]\d)?$').hasMatch(text)) {
      return 'Utiliza como máximo un decimal.';
    }

    return null;
  }
}
