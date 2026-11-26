import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

typedef IconoHuge = List<List<dynamic>>;

/// Íconos que se pueden elegir para un libro; la clave es lo que se guarda.
const iconosLibro = <String, IconoHuge>{
  'libro': HugeIcons.strokeRoundedBook01,
  'cuaderno': HugeIcons.strokeRoundedNotebook01,
  'maletin': HugeIcons.strokeRoundedBriefcase01,
  'casa': HugeIcons.strokeRoundedHome01,
  'auto': HugeIcons.strokeRoundedCar01,
  'viaje': HugeIcons.strokeRoundedAirplane01,
  'estudio': HugeIcons.strokeRoundedGraduationScroll,
  'compras': HugeIcons.strokeRoundedShoppingCart01,
  'tarjeta': HugeIcons.strokeRoundedCreditCard,
  'banco': HugeIcons.strokeRoundedBank,
  'billetera': HugeIcons.strokeRoundedWallet01,
  'alcancia': HugeIcons.strokeRoundedPiggyBank,
  'regalo': HugeIcons.strokeRoundedGift,
  'comida': HugeIcons.strokeRoundedRestaurant01,
  'salud': HugeIcons.strokeRoundedMedicine01,
  'juegos': HugeIcons.strokeRoundedGameController01,
  'playa': HugeIcons.strokeRoundedBeach,
  'bebe': HugeIcons.strokeRoundedBaby01,
  'mascota': HugeIcons.strokeRoundedCat,
  'deporte': HugeIcons.strokeRoundedFootball,
  'musica': HugeIcons.strokeRoundedMusic01,
  'herramientas': HugeIcons.strokeRoundedWrench01,
  'planta': HugeIcons.strokeRoundedPlant01,
  'monedas': HugeIcons.strokeRoundedCoins01,
};

/// Un valor guardado que no exista (p. ej. un emoji anterior) usa el libro.
IconoHuge iconoLibro(String? clave) =>
    iconosLibro[clave] ?? HugeIcons.strokeRoundedBook01;

const _iconosCategoria = <String, IconoHuge>{
  'Alimentación': HugeIcons.strokeRoundedRestaurant01,
  'Transporte': HugeIcons.strokeRoundedBus01,
  'Hogar': HugeIcons.strokeRoundedHome01,
  'Salario': HugeIcons.strokeRoundedBriefcase01,
  'Comisión': HugeIcons.strokeRoundedInvoice01,
  'Otros': HugeIcons.strokeRoundedFolder01,
  'Salud': HugeIcons.strokeRoundedMedicine01,
  'Educación': HugeIcons.strokeRoundedGraduationScroll,
  'Ahorro': HugeIcons.strokeRoundedCoins01,
  'Viajes': HugeIcons.strokeRoundedLuggage01,
  'Ropa': HugeIcons.strokeRoundedShirt01,
  'Servicios': HugeIcons.strokeRoundedInvoice01,
  'Ocio': HugeIcons.strokeRoundedGameController01,
  'Freelance': HugeIcons.strokeRoundedMoney01,
};

IconoHuge iconoCategoria(String categoria) =>
    _iconosCategoria[categoria] ?? HugeIcons.strokeRoundedTag01;

const iconoIngreso = HugeIcons.strokeRoundedArrowDownLeft01;
const iconoGasto = HugeIcons.strokeRoundedArrowUpRight01;
const iconoTransferencia = HugeIcons.strokeRoundedArrowLeftRight;
const iconoCuenta = HugeIcons.strokeRoundedWallet01;

Widget iconoHuge(IconoHuge icono, {double size = 22, Color? color}) =>
    HugeIcon(icon: icono, size: size, color: color ?? const Color(0xFF3F2F5E));

/// Ícono de una cuenta según su tipo.
IconoHuge iconoCuentaTipo(String tipo) => switch (tipo) {
  'Por pagar' => iconoGasto,
  'Por cobrar' => iconoIngreso,
  'Crédito' => HugeIcons.strokeRoundedCreditCard,
  'Banco' => HugeIcons.strokeRoundedBank,
  'Efectivo' => HugeIcons.strokeRoundedMoney01,
  'Ahorro' || 'Inversión' => HugeIcons.strokeRoundedPiggyBank,
  _ => iconoCuenta,
};
