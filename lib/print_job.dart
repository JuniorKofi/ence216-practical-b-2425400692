class PrintJob {
  final int? id; // null until SQLite assigns the row id
  final String ticketNo;
  final String customer;
  final String service;
  final int pages;
  final String? phone; // added in schema v2

  const PrintJob({
    this.id,
    required this.ticketNo,
    required this.customer,
    required this.service,
    required this.pages,
    this.phone,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'ticketNo': ticketNo,
        'customer': customer,
        'service': service,
        'pages': pages,
        'phone': phone,
      };

  factory PrintJob.fromMap(Map<String, Object?> m) => PrintJob(
        id: m['id'] as int?,
        ticketNo: m['ticketNo'] as String,
        customer: m['customer'] as String,
        service: m['service'] as String,
        pages: m['pages'] as int,
        phone: m['phone'] as String?,
      );

  PrintJob copyWith({
    int? id,
    String? ticketNo,
    String? customer,
    String? service,
    int? pages,
    String? phone,
  }) =>
      PrintJob(
        id: id ?? this.id,
        ticketNo: ticketNo ?? this.ticketNo,
        customer: customer ?? this.customer,
        service: service ?? this.service,
        pages: pages ?? this.pages,
        phone: phone ?? this.phone,
      );
}
