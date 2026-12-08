class HomeState {
  final String user;
  final String company;
  final List<String> roles;
  final List<TripSummary> trips;
  final List<String> cylinderTypes;
  final List<String> saleTypes;
  final List<String> complaintTypes;

  const HomeState({
    required this.user,
    this.company = '',
    required this.roles,
    required this.trips,
    required this.cylinderTypes,
    required this.saleTypes,
    required this.complaintTypes,
  });

  factory HomeState.fromJson(Map<String, dynamic> json) {
    return HomeState(
      user: (json['user'] ?? '').toString(),
      company: (json['company'] ?? '').toString(),
      roles: List<String>.from(json['roles'] ?? const []),
      trips: (json['trips'] as List? ?? const [])
          .map((e) => TripSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      cylinderTypes: List<String>.from(json['cylinder_types'] ?? const []),
      saleTypes: List<String>.from(
        json['sale_types'] ??
            const [
              'Refill',
              'Refill + Temporary Loan',
              'Refill + Permanent Loan',
              'New Cylinder',
            ],
      ),
      complaintTypes: List<String>.from(
        json['complaint_types'] ??
            const ['Gas Quantity', 'Gas Leak', 'Faulty Valve', 'Other'],
      ),
    );
  }
}

class TripSummary {
  final String name;
  final String vehicle;
  final String route;
  final String tripDate;
  final String vehicleWarehouse;

  const TripSummary({
    required this.name,
    required this.vehicle,
    required this.route,
    required this.tripDate,
    required this.vehicleWarehouse,
  });

  factory TripSummary.fromJson(Map<String, dynamic> json) {
    return TripSummary(
      name: (json['name'] ?? '').toString(),
      vehicle: (json['vehicle'] ?? '').toString(),
      route: (json['route'] ?? '').toString(),
      tripDate: (json['trip_date'] ?? '').toString(),
      vehicleWarehouse: (json['vehicle_warehouse'] ?? '').toString(),
    );
  }
}

class VehicleStockRow {
  final String cylinderType;
  final int full;
  final int empty;

  const VehicleStockRow({
    required this.cylinderType,
    required this.full,
    required this.empty,
  });

  factory VehicleStockRow.fromJson(Map<String, dynamic> json) {
    return VehicleStockRow(
      cylinderType: (json['cylinder_type'] ?? '').toString(),
      full: (json['full'] as num?)?.toInt() ?? 0,
      empty: (json['empty'] as num?)?.toInt() ?? 0,
    );
  }
}

class TripCollections {
  final double expectedCash;
  final double expectedCheques;
  final double creditSales;

  const TripCollections({
    required this.expectedCash,
    required this.expectedCheques,
    required this.creditSales,
  });

  factory TripCollections.fromJson(Map<String, dynamic> json) {
    return TripCollections(
      expectedCash: (json['expected_cash'] as num?)?.toDouble() ?? 0,
      expectedCheques: (json['expected_cheques'] as num?)?.toDouble() ?? 0,
      creditSales: (json['credit_sales'] as num?)?.toDouble() ?? 0,
    );
  }
}

class TripDetail {
  final String name;
  final String vehicle;
  final String route;
  final List<VehicleStockRow> stock;
  final TripCollections collections;

  const TripDetail({
    required this.name,
    required this.vehicle,
    required this.route,
    required this.stock,
    required this.collections,
  });

  factory TripDetail.fromJson(Map<String, dynamic> json) {
    return TripDetail(
      name: (json['name'] ?? '').toString(),
      vehicle: (json['vehicle'] ?? '').toString(),
      route: (json['route'] ?? '').toString(),
      stock: (json['stock'] as List? ?? const [])
          .map((e) => VehicleStockRow.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      collections: TripCollections.fromJson(
        Map<String, dynamic>.from(json['collections'] ?? const {}),
      ),
    );
  }
}

class TripSaleRow {
  final String name;
  final String customerName;
  final double grandTotal;
  final String paymentMethod;
  final String postingTime;

  const TripSaleRow({
    required this.name,
    required this.customerName,
    required this.grandTotal,
    required this.paymentMethod,
    required this.postingTime,
  });

  factory TripSaleRow.fromJson(Map<String, dynamic> json) {
    return TripSaleRow(
      name: (json['name'] ?? '').toString(),
      customerName: (json['customer_name'] ?? '').toString(),
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0,
      paymentMethod: (json['gas_payment_method'] ?? 'Cash').toString(),
      postingTime: (json['posting_time'] ?? '').toString(),
    );
  }
}

class CustomerSearchHit {
  final String name;
  final String customerName;
  final String customerGroup;
  final String? creditClass;

  const CustomerSearchHit({
    required this.name,
    required this.customerName,
    required this.customerGroup,
    this.creditClass,
  });

  factory CustomerSearchHit.fromJson(Map<String, dynamic> json) {
    return CustomerSearchHit(
      name: (json['name'] ?? '').toString(),
      customerName: (json['customer_name'] ?? '').toString(),
      customerGroup: (json['customer_group'] ?? '').toString(),
      creditClass: json['credit_class']?.toString(),
    );
  }
}

class CreditPosition {
  final String? creditClass;
  final double limit;
  final double owed;
  final double? left;

  const CreditPosition({
    this.creditClass,
    required this.limit,
    required this.owed,
    this.left,
  });

  factory CreditPosition.fromJson(Map<String, dynamic> json) {
    return CreditPosition(
      creditClass: json['credit_class']?.toString(),
      limit: (json['limit'] as num?)?.toDouble() ?? 0,
      owed: (json['owed'] as num?)?.toDouble() ?? 0,
      left: (json['left'] as num?)?.toDouble(),
    );
  }
}

class OpenLoanItem {
  final String cylinderType;
  final int outstanding;

  const OpenLoanItem({required this.cylinderType, required this.outstanding});

  factory OpenLoanItem.fromJson(Map<String, dynamic> json) {
    return OpenLoanItem(
      cylinderType: (json['cylinder_type'] ?? '').toString(),
      outstanding: (json['outstanding'] as num?)?.toInt() ?? 0,
    );
  }
}

class OpenLoan {
  final String name;
  final String loanType;
  final String dueDate;
  final String status;
  final List<OpenLoanItem> items;

  const OpenLoan({
    required this.name,
    required this.loanType,
    required this.dueDate,
    required this.status,
    required this.items,
  });

  factory OpenLoan.fromJson(Map<String, dynamic> json) {
    return OpenLoan(
      name: (json['name'] ?? '').toString(),
      loanType: (json['loan_type'] ?? '').toString(),
      dueDate: (json['due_date'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      items: (json['items'] as List? ?? const [])
          .map((e) => OpenLoanItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class LastOrderLine {
  final String cylinderType;
  final int qty;
  final String saleType;

  const LastOrderLine({
    required this.cylinderType,
    required this.qty,
    required this.saleType,
  });

  factory LastOrderLine.fromJson(Map<String, dynamic> json) {
    return LastOrderLine(
      cylinderType: (json['cylinder_type'] ?? '').toString(),
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      saleType: (json['sale_type'] ?? 'Refill').toString(),
    );
  }
}

class CustomerDetail {
  final String name;
  final String customerName;
  final String priceList;
  final Map<String, double?> prices;
  final Map<String, double?> newPrices;
  final bool canBuyOnCredit;
  final CreditPosition credit;
  final List<OpenLoan> loans;
  final List<LastOrderLine> lastOrder;

  const CustomerDetail({
    required this.name,
    required this.customerName,
    required this.priceList,
    required this.prices,
    required this.newPrices,
    required this.canBuyOnCredit,
    required this.credit,
    required this.loans,
    required this.lastOrder,
  });

  factory CustomerDetail.fromJson(Map<String, dynamic> json) {
    Map<String, double?> parsePrices(dynamic raw) {
      final out = <String, double?>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          out[k.toString()] = (v as num?)?.toDouble();
        });
      }
      return out;
    }

    return CustomerDetail(
      name: (json['name'] ?? '').toString(),
      customerName: (json['customer_name'] ?? '').toString(),
      priceList: (json['price_list'] ?? '').toString(),
      prices: parsePrices(json['prices']),
      newPrices: parsePrices(json['new_prices']),
      canBuyOnCredit: json['can_buy_on_credit'] == true,
      credit: CreditPosition.fromJson(
        Map<String, dynamic>.from(json['credit'] ?? const {}),
      ),
      loans: (json['loans'] as List? ?? const [])
          .map((e) => OpenLoan.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      lastOrder: (json['last_order'] as List? ?? const [])
          .map((e) => LastOrderLine.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class VoucherPreview {
  final String code;
  final String campaign;
  final double discountAmount;
  final String? cylinderType;

  const VoucherPreview({
    required this.code,
    required this.campaign,
    required this.discountAmount,
    this.cylinderType,
  });

  factory VoucherPreview.fromJson(Map<String, dynamic> json) {
    return VoucherPreview(
      code: (json['code'] ?? '').toString(),
      campaign: (json['campaign'] ?? '').toString(),
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
      cylinderType: json['cylinder_type']?.toString(),
    );
  }
}

class SaleReceipt {
  final String name;
  final double grandTotal;
  final String currency;
  final String receiptUrl;
  final String pdfUrl;

  const SaleReceipt({
    required this.name,
    required this.grandTotal,
    required this.currency,
    required this.receiptUrl,
    required this.pdfUrl,
  });

  factory SaleReceipt.fromJson(Map<String, dynamic> json) {
    return SaleReceipt(
      name: (json['name'] ?? '').toString(),
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'LKR').toString(),
      receiptUrl: (json['receipt_url'] ?? '').toString(),
      pdfUrl: (json['pdf_url'] ?? '').toString(),
    );
  }
}

class YardTrip {
  final String name;
  final String vehicle;
  final String driverName;
  final String route;
  final String status;
  final String tripDate;
  final String? leftGateOn;
  final String? qrCode;
  final bool supervisorLoadSubmitted;
  final bool securityLoadSubmitted;
  final bool supervisorReturnSubmitted;
  final bool securityReturnSubmitted;

  const YardTrip({
    required this.name,
    required this.vehicle,
    required this.driverName,
    required this.route,
    required this.status,
    required this.tripDate,
    this.leftGateOn,
    this.qrCode,
    required this.supervisorLoadSubmitted,
    required this.securityLoadSubmitted,
    required this.supervisorReturnSubmitted,
    required this.securityReturnSubmitted,
  });

  factory YardTrip.fromJson(Map<String, dynamic> json) {
    return YardTrip(
      name: (json['name'] ?? '').toString(),
      vehicle: (json['vehicle'] ?? '').toString(),
      driverName: (json['driver_name'] ?? json['driver'] ?? '').toString(),
      route: (json['route'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      tripDate: (json['trip_date'] ?? '').toString(),
      leftGateOn: json['left_gate_on']?.toString(),
      qrCode: json['qr_code']?.toString(),
      supervisorLoadSubmitted: json['supervisor_load_submitted'] == 1 ||
          json['supervisor_load_submitted'] == true,
      securityLoadSubmitted: json['security_load_submitted'] == 1 ||
          json['security_load_submitted'] == true,
      supervisorReturnSubmitted: json['supervisor_return_submitted'] == 1 ||
          json['supervisor_return_submitted'] == true,
      securityReturnSubmitted: json['security_return_submitted'] == 1 ||
          json['security_return_submitted'] == true,
    );
  }
}

class CountDifference {
  final String cylinderType;
  final String state;
  final num difference;

  const CountDifference({
    required this.cylinderType,
    required this.state,
    required this.difference,
  });

  factory CountDifference.fromJson(Map<String, dynamic> json) {
    return CountDifference(
      cylinderType: (json['cylinder_type'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      difference: (json['difference'] as num?) ?? 0,
    );
  }
}

class CountSheet {
  final String trip;
  final String vehicle;
  final String status;
  final String count;
  final bool isTotal;
  final bool isOpen;
  final bool isSubmitted;
  final bool withEmpties;
  final List<String> cylinderTypes;
  final List<CountDifference> differences;

  const CountSheet({
    required this.trip,
    required this.vehicle,
    required this.status,
    required this.count,
    required this.isTotal,
    required this.isOpen,
    required this.isSubmitted,
    required this.withEmpties,
    required this.cylinderTypes,
    required this.differences,
  });

  factory CountSheet.fromJson(Map<String, dynamic> json) {
    return CountSheet(
      trip: (json['trip'] ?? '').toString(),
      vehicle: (json['vehicle'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      count: (json['count'] ?? '').toString(),
      isTotal: json['is_total'] == true,
      isOpen: json['is_open'] == true,
      isSubmitted: json['is_submitted'] == true,
      withEmpties: json['with_empties'] == true,
      cylinderTypes: List<String>.from(json['cylinder_types'] ?? const []),
      differences: (json['differences'] as List? ?? const [])
          .map((e) => CountDifference.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class GateStatus {
  final bool ok;
  final String message;
  final String? trip;
  final String? vehicle;
  final String? driver;
  final List<VehicleStockRow> loaded;

  const GateStatus({
    required this.ok,
    required this.message,
    this.trip,
    this.vehicle,
    this.driver,
    required this.loaded,
  });

  factory GateStatus.fromJson(Map<String, dynamic> json) {
    return GateStatus(
      ok: json['ok'] == true,
      message: (json['message'] ?? '').toString(),
      trip: json['trip']?.toString(),
      vehicle: json['vehicle']?.toString(),
      driver: json['driver']?.toString(),
      loaded: (json['loaded'] as List? ?? const [])
          .map((e) => VehicleStockRow.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CashierSettlement {
  final String name;
  final String vehicle;
  final String driverName;
  final String status;
  final String tripDate;
  final double expectedCash;
  final double expectedCheques;
  final double creditSales;

  const CashierSettlement({
    required this.name,
    required this.vehicle,
    required this.driverName,
    required this.status,
    required this.tripDate,
    required this.expectedCash,
    required this.expectedCheques,
    required this.creditSales,
  });

  factory CashierSettlement.fromJson(Map<String, dynamic> json) {
    return CashierSettlement(
      name: (json['name'] ?? '').toString(),
      vehicle: (json['vehicle'] ?? '').toString(),
      driverName: (json['driver_name'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      tripDate: (json['trip_date'] ?? '').toString(),
      expectedCash: (json['expected_cash'] as num?)?.toDouble() ?? 0,
      expectedCheques: (json['expected_cheques'] as num?)?.toDouble() ?? 0,
      creditSales: (json['credit_sales'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DecisionsPayload {
  final List<Map<String, dynamic>> trips;
  final List<Map<String, dynamic>> freeIssues;
  final List<Map<String, dynamic>> creditRequests;
  final List<Map<String, dynamic>> loans;

  const DecisionsPayload({
    required this.trips,
    required this.freeIssues,
    required this.creditRequests,
    required this.loans,
  });

  factory DecisionsPayload.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> listOfMaps(dynamic v) =>
        (v as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
    return DecisionsPayload(
      trips: listOfMaps(json['trips']),
      freeIssues: listOfMaps(json['free_issues']),
      creditRequests: listOfMaps(json['credit_requests']),
      loans: listOfMaps(json['loans']),
    );
  }

  int get totalCount =>
      trips.length + freeIssues.length + creditRequests.length + loans.length;
}
