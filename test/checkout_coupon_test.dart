import 'package:e_commerce/app/modules/checkout/controllers/checkout_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts assignment promo codes case-insensitively', () {
    expect(CheckoutController.isValidCouponCode('SMKBISA'), isTrue);
    expect(CheckoutController.isValidCouponCode(' kicks10 '), isTrue);
    expect(CheckoutController.isValidCouponCode('SNEKISA'), isFalse);
    expect(CheckoutController.isValidCouponCode('INVALID'), isFalse);
  });
}
