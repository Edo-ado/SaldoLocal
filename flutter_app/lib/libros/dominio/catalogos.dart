enum TipoCatalogo {
  categoria('Categorías', 'Categoría'),
  miembro('Miembros', 'Miembro'),
  etiqueta('Etiquetas', 'Etiqueta');

  const TipoCatalogo(this.plural, this.singular);
  final String plural;
  final String singular;
}
